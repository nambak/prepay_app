import 'package:flutter/foundation.dart';

import '../../domain/models/saved.dart';
import '../../domain/models/store.dart';
import '../services/api_client.dart';
import 'auth_repository.dart';
import 'store_repository.dart';

// 저장한 가게와 저장 리스트를 가진 곳. 북마크가 있는 화면과 저장 화면이 모두 이것을 본다
// 로그아웃하면 비우고, 다른 회원으로 로그인하면 처음부터 다시 받는다
class SavedRepository extends ChangeNotifier {
  new({required this._apiClient, required AuthRepository authRepository}) {
    authRepository.addListener(() {
      if (!authRepository.isLoggedIn) _clear();
    });
  }

  final ApiClient _apiClient;

  List<SavedList> _lists = [];
  Map<int, SavedStore> _stores = {}; // 가게 id로 찾는다
  SavedLimits? _limits;
  bool _failed = false;

  // 받는 중인 요청. 받는 중에 또 부르면 같은 요청을 기다린다
  Future<bool>? _loading;

  // 로그아웃할 때마다 늘린다. 로그아웃 전에 보낸 요청의 응답을 버린다
  int _session = 0;

  // 담기 요청을 보내는 중인 가게
  final _sending = <int, _Sending>{};

  // 받은 적이 있는지. limits는 받은 뒤에만 있다
  bool get loaded => _limits != null;

  bool get failed => _failed;

  // 기본 리스트 먼저, 그다음은 만든 순으로
  List<SavedList> get lists => _lists;

  // 처음 저장한 시각이 늦은 순. 같으면 서버처럼 가게 id가 큰 순
  List<SavedStore> get stores => _stores.values.toList()
    ..sort(
      (a, b) => switch (b.savedAt.compareTo(a.savedAt)) {
        0 => b.store.id.compareTo(a.store.id),
        final order => order,
      },
    );

  SavedLimits? get limits => _limits;

  SavedList? get defaultList =>
      _lists.where((list) => list.isDefault).firstOrNull;

  bool isSaved(int storeId) => _stores.containsKey(storeId);

  Set<int> listIdsOf(int storeId) => _stores[storeId]?.listIds ?? const {};

  // 서버에서 다시 받는다. 실패하면 받아 둔 것은 그대로 두고 failed가 된다
  Future<bool> load() => _loading ??= _load();

  // 받은 적이 있으면 다시 받지 않는다
  Future<bool> ensureLoaded() async => loaded || await load();

  Future<bool> _load() async {
    final session = _session;
    try {
      final json = await _apiClient.getSaved();
      // 그사이 로그아웃했으면 앞 회원의 응답이라 버린다
      if (session != _session) return false;

      final stores = [
        for (final store in json['stores'] as List)
          _savedStoreFromJson(store as JsonMap),
      ];
      _lists = [
        for (final list in json['lists'] as List)
          _listFromJson(list as JsonMap),
      ];
      _stores = {for (final saved in stores) saved.store.id: saved};
      _limits = _limitsFromJson(json['limits'] as JsonMap);
      _failed = false;
    } catch (error) {
      if (session != _session) return false;
      debugPrint('저장한 가게 불러오기 실패: $error');
      _failed = true;
    }
    _loading = null;
    notifyListeners();
    return !_failed;
  }

  // 가게를 담을 리스트를 통째로 정한다. 빈 집합이면 저장 취소
  // 화면이 바로 바뀌게 상태를 먼저 바꾸고 보낸다. 실패하면 서버에 있는 상태로 되돌리고 예외를 던진다
  Future<void> setLists(StoreSummary store, Set<int> listIds) async {
    final id = store.id;
    final sending = _sending[id] ??= _Sending(_stores[id]);
    _replace(
      id,
      listIds.isEmpty
          ? null
          : SavedStore(
              store: store,
              listIds: listIds,
              savedAt: _stores[id]?.savedAt ?? DateTime.now(),
            ),
    );

    // 같은 가게는 앞 요청이 끝난 뒤 보내서, 마지막으로 누른 상태가 서버에 남게 한다
    final request = _sendAfter(sending.last, id, listIds);
    sending.last = request;

    // 뒤에 누른 요청이 있거나 그사이 로그아웃했으면, 화면은 그대로 두고 결과도 알리지 않는다
    bool isLast() => _sending[id]?.last == request;

    try {
      final json = await request;
      final savedIds = _listIdsFromJson(json);
      sending.confirmed = savedIds.isEmpty
          ? null
          : SavedStore(
              store: store,
              listIds: savedIds,
              savedAt: DateTime.parse(json['saved_at'] as String),
            );
    } catch (_) {
      if (isLast()) rethrow;
    } finally {
      // 마지막 요청이면 서버에 반영된 상태로 맞춘다. 실패했으면 confirmed가 그대로라서 되돌아간다
      if (isLast()) {
        _sending.remove(id);
        _replace(id, sending.confirmed);
      }
    }
  }

  Future<JsonMap> _sendAfter(
    Future<JsonMap>? previous,
    int storeId,
    Set<int> listIds,
  ) async {
    final session = _session;
    try {
      await previous;
    } catch (_) {
      // 앞 요청의 실패는 요청한 쪽이 처리한다
    }
    // 기다리는 사이 로그아웃했으면 보내지 않는다. 다음 회원의 토큰으로 나가면 그 회원의 저장이 바뀐다
    if (session != _session) throw StateError('로그아웃해서 보내지 않는 담기 요청');
    return _apiClient.putSaved(storeId, listIds.toList()..sort());
  }

  // 서버가 만든 뒤에 목록 끝에 추가한다
  Future<SavedList> createList(String name) async {
    final session = _session;
    final json = await _apiClient.createSavedList(name);
    // 그사이 로그아웃했으면 앞 회원의 리스트라 넣지 않는다
    if (session != _session) throw StateError('로그아웃해서 버린 리스트');
    final list = _listFromJson(json);
    _lists = [..._lists, list];
    notifyListeners();
    return list;
  }

  Future<void> renameList(int id, String name) async {
    final renamed = _listFromJson(await _apiClient.renameSavedList(id, name));
    _lists = [for (final list in _lists) list.id == id ? renamed : list];
    notifyListeners();
  }

  // 지운 리스트에만 있던 가게는 서버처럼 기본 리스트로 옮긴다(담은 시각은 그대로)
  // 다시 받지 않는다. 받는 중에 확정된 담기를 늦게 온 응답이 덮어쓰기 때문
  Future<void> deleteList(int id) async {
    // 늦게 온 응답이나 되돌리기가 지운 리스트에 다시 넣지 않게 보내는 중인 담기가 끝난 뒤 지운다
    // 지우는 동안에는 확인 창이 화면을 막아서 새 담기가 시작되지 않는다
    while (_sending.isNotEmpty) {
      await _sending.values.first.last?.then((_) {}, onError: (_) {});
    }
    await _apiClient.deleteSavedList(id);
    for (final saved in _stores.values.toList()) {
      if (!saved.listIds.contains(id)) continue;
      final rest = saved.listIds.difference({id});
      _replace(
        saved.store.id,
        SavedStore(
          store: saved.store,
          listIds: rest.isEmpty ? {defaultList!.id} : rest,
          savedAt: saved.savedAt,
        ),
      );
    }
    _lists = [
      for (final list in _lists)
        if (list.id != id) list,
    ];
    notifyListeners();
  }

  // 가게 하나의 저장 상태를 바꾸고, 바뀐 만큼 리스트의 가게 수를 고친다. saved가 null이면 저장 취소
  void _replace(int storeId, SavedStore? saved) {
    final before = listIdsOf(storeId);
    final after = saved?.listIds ?? const {};
    int change(int listId) =>
        (after.contains(listId) ? 1 : 0) - (before.contains(listId) ? 1 : 0);

    _lists = [
      for (final list in _lists)
        SavedList(
          id: list.id,
          name: list.name,
          isDefault: list.isDefault,
          storeCount: list.storeCount + change(list.id),
        ),
    ];
    if (saved == null) {
      _stores.remove(storeId);
    } else {
      _stores[storeId] = saved;
    }
    notifyListeners();
  }

  void _clear() {
    _session++;
    _lists = [];
    _stores = {};
    _limits = null;
    _failed = false;
    _loading = null;
    _sending.clear();
    notifyListeners();
  }
}

// 가게 하나에 보내는 담기 요청들
class _Sending {
  new(this.confirmed);

  // 서버에 마지막으로 반영된 저장 상태. 마지막 요청이 실패하면 이것으로 되돌린다
  SavedStore? confirmed;

  // 마지막으로 보낸 요청. 다음 요청은 이것이 끝난 뒤에 보낸다
  Future<JsonMap>? last;
}

// 서버 JSON(snake_case)을 앱 모델로 바꾼다
SavedList _listFromJson(JsonMap json) => SavedList(
  id: json['id'] as int,
  name: json['name'] as String,
  isDefault: json['is_default'] as bool,
  storeCount: json['store_count'] as int,
);

SavedStore _savedStoreFromJson(JsonMap json) => SavedStore(
  store: storeSummaryFromJson(json),
  listIds: _listIdsFromJson(json),
  savedAt: DateTime.parse(json['saved_at'] as String),
);

SavedLimits _limitsFromJson(JsonMap json) => SavedLimits(
  nameLength: json['name_length'] as int,
  listCount: json['list_count'] as int,
);

Set<int> _listIdsFromJson(JsonMap json) => {
  for (final id in json['list_ids'] as List) id as int,
};
