import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:prepay_app/data/repositories/auth_repository.dart';
import 'package:prepay_app/data/repositories/saved_repository.dart';
import 'package:prepay_app/data/services/api_client.dart';
import 'package:prepay_app/domain/models/store.dart';

final _cafe = StoreSummary(
  id: 3,
  name: '하루카페 강남점',
  kind: StoreKind.cafe,
  maxDiscountRate: 5,
);

// 서버 응답 조각
final _defaultList = {
  'id': 1,
  'name': '기본 리스트',
  'is_default': true,
  'store_count': 0,
};
final _gangnamList = {
  'id': 7,
  'name': '강남 맛집',
  'is_default': false,
  'store_count': 0,
};
final _cafeJson = {
  'id': 3,
  'name': '하루카페 강남점',
  'kind': 'cafe',
  'max_discount_rate': 5,
  'list_ids': [1, 7],
  'saved_at': '2026-11-30T11:00:00+09:00',
};
final _flowerJson = {
  'id': 5,
  'name': '봄꽃집',
  'kind': 'shop',
  'max_discount_rate': null,
  'list_ids': [1],
  'saved_at': '2026-11-29T18:30:00+09:00',
};

// GET /api/saved 응답
JsonMap _saved(List<JsonMap> lists, [List<JsonMap> stores = const []]) => {
  'lists': lists,
  'stores': stores,
  'limits': {'name_length': 15, 'list_count': 20},
};

// 한글이 들어간 JSON 응답
http.Response _json(Object body, [int status = 200]) =>
    http.Response.bytes(utf8.encode(jsonEncode(body)), status);

ApiClient _apiClient(
  Future<http.Response> Function(http.Request request) respond,
) => ApiClient(baseUrl: 'http://test', client: MockClient(respond));

// 받은 요청은 sent에 쌓고, 응답은 respond가 정한다
SavedRepository _repository(
  List<http.Request> sent,
  Future<http.Response> Function(http.Request request) respond,
) {
  final apiClient = _apiClient((request) {
    sent.add(request);
    return respond(request);
  });

  return SavedRepository(
    apiClient: apiClient,
    authRepository: AuthRepository(apiClient: apiClient),
  );
}

Future<void> _login(
  AuthRepository authRepository, [
  String email = 'a@email.com',
]) => authRepository.login(email: email, password: 'password1234');

void main() {
  // 로그인 토큰을 키체인 대신 메모리에 둔다
  setUp(() => FlutterSecureStorage.setMockInitialValues({}));

  group('SavedRepository', () {
    test('저장 응답을 앱 모델로 바꾼다', () async {
      final sent = <http.Request>[];
      final repository = _repository(
        sent,
        (_) async => _json(
          _saved(
            [
              {..._defaultList, 'store_count': 2},
              {..._gangnamList, 'store_count': 1},
            ],
            [_cafeJson, _flowerJson],
          ),
        ),
      );

      expect(await repository.load(), isTrue);

      expect(sent.single.url.path, '/api/saved');
      expect(
        repository.lists.map(
          (list) => (list.id, list.name, list.isDefault, list.storeCount),
        ),
        [(1, '기본 리스트', true, 2), (7, '강남 맛집', false, 1)],
      );
      expect(repository.defaultList?.id, 1);
      expect(repository.stores.map((saved) => saved.store.name), [
        '하루카페 강남점',
        '봄꽃집',
      ]);
      expect(
        repository.stores.first.savedAt,
        DateTime.parse('2026-11-30T11:00:00+09:00'),
      );
      expect(repository.stores.last.store.maxDiscountRate, isNull);
      expect(repository.isSaved(3), isTrue);
      expect(repository.listIdsOf(3), {1, 7});
      expect(repository.limits?.nameLength, 15);
      expect(repository.limits?.listCount, 20);
    });

    test('담으면 먼저 바뀌고 실패하면 되돌린다', () async {
      final repository = _repository(
        [],
        (request) async => request.method == 'GET'
            ? _json(_saved([_defaultList, _gangnamList]))
            : _json({}, 500),
      );
      await repository.load();

      final saving = repository.setLists(_cafe, {1});

      // 응답을 기다리지 않고 바로 바뀐다
      expect(repository.isSaved(3), isTrue);
      expect(repository.lists.first.storeCount, 1);

      await expectLater(saving, throwsA(isA<ApiException>()));
      expect(repository.isSaved(3), isFalse);
      expect(repository.lists.first.storeCount, 0);
    });

    test('빠르게 여러 번 누르면 마지막 상태가 서버에 남는다', () async {
      final sent = <http.Request>[];
      var sending = 0;
      var mostAtOnce = 0;
      final repository = _repository(sent, (request) async {
        if (request.method == 'GET') {
          return _json(_saved([_defaultList, _gangnamList]));
        }
        sending++;
        mostAtOnce = max(mostAtOnce, sending);
        await Future<void>.delayed(Duration(milliseconds: 10));
        sending--;

        final listIds = jsonDecode(request.body)['list_ids'] as List;
        return _json({
          'list_ids': listIds,
          'saved_at': listIds.isEmpty ? null : '2026-12-01T09:00:00+09:00',
        });
      });
      await repository.load();

      // 저장 → 취소 → 저장을 응답을 기다리지 않고 연달아 누른다
      await Future.wait([
        repository.setLists(_cafe, {1}),
        repository.setLists(_cafe, {}),
        repository.setLists(_cafe, {1}),
      ]);

      expect(
        sent
            .where((request) => request.method == 'PUT')
            .map((request) => '${request.url.path} ${request.body}'),
        [
          '/api/stores/3/saved {"list_ids":[1]}',
          '/api/stores/3/saved {"list_ids":[]}',
          '/api/stores/3/saved {"list_ids":[1]}',
        ],
      );
      // 앞 요청이 끝난 뒤에 다음 요청을 보냈다
      expect(mostAtOnce, 1);
      expect(repository.isSaved(3), isTrue);
      expect(repository.lists.first.storeCount, 1);
    });

    test('앞 요청이 실패해도 뒤에 누른 요청이 성공하면 조용히 그 상태로 남는다', () async {
      var puts = 0;
      final repository = _repository([], (request) async {
        if (request.method == 'GET') {
          return _json(_saved([_defaultList, _gangnamList]));
        }
        // 첫 담기 요청만 실패한다
        if (++puts == 1) return _json({}, 500);
        return _json({
          'list_ids': [7],
          'saved_at': '2026-12-01T09:00:00+09:00',
        });
      });
      await repository.load();

      final first = repository.setLists(_cafe, {1});
      final second = repository.setLists(_cafe, {7});

      // 밀린 요청은 실패해도 예외를 던지지 않는다
      await first;
      await second;
      expect(repository.listIdsOf(3), {7});
      expect(repository.lists.map((list) => list.storeCount), [0, 1]);
    });

    test('새로 담은 가게는 서버가 준 시각으로 맨 앞에 온다', () async {
      final repository = _repository(
        [],
        (request) async => request.method == 'GET'
            ? _json(
                _saved(
                  [
                    {..._defaultList, 'store_count': 1},
                    _gangnamList,
                  ],
                  [_flowerJson],
                ),
              )
            : _json({
                'list_ids': [7],
                'saved_at': '2026-12-01T09:00:00+09:00',
              }),
      );
      await repository.load();

      await repository.setLists(_cafe, {7});

      expect(repository.stores.map((saved) => saved.store.id), [3, 5]);
      expect(
        repository.stores.first.savedAt,
        DateTime.parse('2026-12-01T09:00:00+09:00'),
      );
      expect(repository.lists.map((list) => list.storeCount), [1, 1]);
    });

    test('로그아웃하면 비우고, 다른 회원으로 로그인하면 그 회원 것만 받는다', () async {
      final apiClient = _apiClient(
        (request) async => switch (request.url.path) {
          '/api/login' => _json({
            'token': jsonDecode(request.body)['email'] == 'a@email.com'
                ? '1|a'
                : '2|b',
          }),
          '/api/logout' => http.Response('', 204),
          _ => _json(
            _saved(
              [_defaultList],
              [
                request.headers['Authorization'] == 'Bearer 1|a'
                    ? _cafeJson
                    : _flowerJson,
              ],
            ),
          ),
        },
      );
      final authRepository = AuthRepository(apiClient: apiClient);
      final repository = SavedRepository(
        apiClient: apiClient,
        authRepository: authRepository,
      );

      await _login(authRepository);
      await repository.load();
      expect(repository.isSaved(3), isTrue);

      await authRepository.logout();
      expect(repository.loaded, isFalse);
      expect(repository.lists, isEmpty);
      expect(repository.stores, isEmpty);

      await _login(authRepository, 'b@email.com');
      expect(await repository.ensureLoaded(), isTrue);
      expect(repository.stores.map((saved) => saved.store.id), [5]);
    });

    test('로그아웃 전에 보낸 요청의 응답은 버린다', () async {
      final response = Completer<http.Response>();
      final apiClient = _apiClient(
        (request) => switch (request.url.path) {
          '/api/login' => Future.value(_json({'token': '1|a'})),
          '/api/logout' => Future.value(http.Response('', 204)),
          _ => response.future,
        },
      );
      final authRepository = AuthRepository(apiClient: apiClient);
      final repository = SavedRepository(
        apiClient: apiClient,
        authRepository: authRepository,
      );
      await _login(authRepository);

      final loading = repository.load();
      await authRepository.logout();
      response.complete(_json(_saved([_defaultList], [_cafeJson])));

      expect(await loading, isFalse);
      expect(repository.loaded, isFalse);
      expect(repository.stores, isEmpty);

      // 다시 로그인하면 버린 요청을 기다리지 않고 새로 받는다
      await _login(authRepository);
      expect(await repository.load(), isTrue);
    });

    test('리스트를 만들거나 이름을 바꾸면 서버 응답으로 바뀐다', () async {
      final sent = <http.Request>[];
      final repository = _repository(
        sent,
        (request) async => switch (request.method) {
          'POST' => _json({
            'id': 8,
            'name': '데이트',
            'is_default': false,
            'store_count': 0,
          }, 201),
          'PUT' => _json({..._gangnamList, 'name': '강남 카페'}),
          _ => _json(_saved([_defaultList, _gangnamList])),
        },
      );
      await repository.load();

      final created = await repository.createList('데이트');
      await repository.renameList(7, '강남 카페');

      expect(created.id, 8);
      expect(repository.lists.map((list) => list.name), [
        '기본 리스트',
        '강남 카페',
        '데이트',
      ]);
      expect(
        sent
            .skip(1)
            .map(
              (request) =>
                  '${request.method} ${request.url.path} ${request.body}',
            ),
        [
          'POST /api/saved-lists {"name":"데이트"}',
          'PUT /api/saved-lists/7 {"name":"강남 카페"}',
        ],
      );
    });

    test('리스트를 지우면 다시 받는다', () async {
      final sent = <http.Request>[];
      final repository = _repository(
        sent,
        (request) async => switch (request.method) {
          'DELETE' => http.Response('', 204),
          // 지운 뒤에 받으면 지운 리스트가 없다
          _ => _json(
            _saved(
              sent.any((request) => request.method == 'DELETE')
                  ? [_defaultList]
                  : [_defaultList, _gangnamList],
            ),
          ),
        },
      );
      await repository.load();

      await repository.deleteList(7);

      expect(sent.map((request) => '${request.method} ${request.url.path}'), [
        'GET /api/saved',
        'DELETE /api/saved-lists/7',
        'GET /api/saved',
      ]);
      expect(repository.lists.map((list) => list.id), [1]);
    });
  });
}
