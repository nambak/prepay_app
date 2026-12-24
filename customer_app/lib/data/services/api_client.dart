import 'dart:convert';

import 'package:http/http.dart' as http;

typedef JsonMap = Map<String, dynamic>;

// 서버가 2xx가 아닌 응답을 준 경우. 상태 코드로 무엇이 잘못됐는지 알 수 있다.
class ApiException implements Exception {
  const new(this.statusCode);

  final int statusCode;

  @override
  String toString() => 'ApiException: HTTP $statusCode';
}

// 서버(server/)의 api 호출. JSON을 주고받기만 하고, 앱 모델로 바꾸는 것은 repository가 한다.
class ApiClient {
  new({required this._baseUrl, http.Client? client})
    : _client = client ?? http.Client();

  static const _timeout = Duration(seconds: 10);

  final String _baseUrl;
  final http.Client _client;

  // 로그인해서 받은 토큰. 있으면 모든 요청에 붙인다.
  String? token;

  // 토큰이 있는데 서버가 401을 응답한 경우(토큰이 지워졌거나 만료된 경우)
  void Function()? onUnauthorized;

  // 요청 공통
  Future<JsonMap> _get(String path, [Map<String, String>? query]) async =>
      _decode(
        await _client
            .get(_uri(path, query), headers: _headers())
            .timeout(_timeout),
      );

  Future<JsonMap> _post(String path, [Map<String, Object?>? body]) async =>
      _decode(
        await _client
            .post(_uri(path), headers: _headers(), body: jsonEncode(body ?? {}))
            .timeout(_timeout),
      );

  Future<JsonMap> _put(String path, Map<String, Object?> body) async => _decode(
    await _client
        .put(_uri(path), headers: _headers(), body: jsonEncode(body))
        .timeout(_timeout),
  );

  Future<JsonMap> _delete(String path) async => _decode(
    await _client.delete(_uri(path), headers: _headers()).timeout(_timeout),
  );

  Uri _uri(String path, [Map<String, String>? query]) =>
      Uri.parse('$_baseUrl$path').replace(queryParameters: query);

  Map<String, String> _headers() => {
    'Accept': 'application/json',
    'Content-Type': 'application/json',
    if (token != null) 'Authorization': 'Bearer $token',
  };

  JsonMap _decode(http.Response response) {
    if (response.statusCode == 401 && token != null) onUnauthorized?.call();
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw ApiException(response.statusCode);
    }

    // 로그아웃(204)처럼 내용이 없는 응답
    if (response.bodyBytes.isEmpty) return {};

    // 서버가 charset을 안 붙여도 한글이 깨지지 않게 바이트에서 직접 읽는다.
    return jsonDecode(utf8.decode(response.bodyBytes)) as JsonMap;
  }

  // ── 로그인·회원 ──

  // 성공하면 토큰을 돌려준다.
  Future<String> login({
    required String email,
    required String password,
  }) async {
    final json = await _post('/api/login', {
      'email': email,
      'password': password,
      'device_name': 'customer_app',
    });

    return json['token'] as String;
  }

  Future<void> logout() => _post('/api/logout');

  Future<JsonMap> getUser() => _get('/api/user');

  Future<void> withdraw() => _delete('/api/user');

  // ── 포인트 ──

  Future<JsonMap> getWallet() => _get('/api/wallet');

  // ── 포인트 내역 ──

  // kind는 charges, uses, service. month를 빼면 그 해 전체
  Future<JsonMap> getHistory(String kind, {required int year, int? month}) =>
      _get('/api/history/$kind', {
        'year': '$year',
        if (month != null) 'month': '$month',
      });

  // ── 가게 ──

  Future<JsonMap> getStores() => _get('/api/stores');

  Future<JsonMap> getStore(int id) => _get('/api/stores/$id');
  Future<JsonMap> getStoreCategories() => _get('/api/store-categories');

  // ── 충전 ──

  Future<JsonMap> charge(int storeId, List<JsonMap> items) =>
      _post('/api/stores/$storeId/charges', {'items': items});

  // ── 쓰기 ──

  Future<JsonMap> usePoints(int storeId, int amount) =>
      _post('/api/stores/$storeId/uses', {'amount': amount});

  // ── 저장한 가게 ──

  Future<JsonMap> getSaved() => _get('/api/saved');

  // 가게를 담을 리스트를 통째로 정한다. 빈 목록이면 저장 취소
  Future<JsonMap> putSaved(int storeId, List<int> listIds) =>
      _put('/api/stores/$storeId/saved', {'list_ids': listIds});

  Future<JsonMap> createSavedList(String name) =>
      _post('/api/saved-lists', {'name': name});

  Future<JsonMap> renameSavedList(int id, String name) =>
      _put('/api/saved-lists/$id', {'name': name});

  Future<void> deleteSavedList(int id) => _delete('/api/saved-lists/$id');

  // ── 그룹 ──

  Future<JsonMap> getGroups() => _get('/api/groups');

  Future<JsonMap> createGroup(JsonMap body) => _post('/api/groups', body);

  Future<JsonMap> getGroup(int id) => _get('/api/groups/$id');

  Future<JsonMap> getGroupMembers(int id) => _get('/api/groups/$id/members');

  Future<void> inviteToGroup(int id, List<int> userIds) =>
      _post('/api/groups/$id/invitations', {'invitee_ids': userIds});

  Future<void> acceptInvitation(int groupId) =>
      _put('/api/groups/$groupId/invitation', {});

  Future<void> declineInvitation(int groupId) =>
      _delete('/api/groups/$groupId/invitation');

  // 전화번호가 주소나 서버 접속 기록에 남지 않게 POST 본문으로 보낸다
  Future<JsonMap> searchUsers({
    required String phone,
    String? name,
    int? groupId,
  }) => _post('/api/users/search', {
    'phone': phone,
    'name': ?name,
    'group_id': ?groupId,
  });
}
