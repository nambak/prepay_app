import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:prepay_app/data/repositories/auth_repository.dart';
import 'package:prepay_app/data/repositories/saved_repository.dart';
import 'package:prepay_app/data/services/api_client.dart';
import 'package:prepay_app/domain/models/store.dart';

// 저장한 가게 테스트(saved_repository_test, bookmark_test, saved_screen_test)가 같이 쓰는
// 가게·응답 조각과 저장 API mocking

final cafe = StoreSummary(
  id: 3,
  name: '하루카페 강남점',
  kind: StoreKind.cafe,
  category: '카페',
  categoryId: 4,
  maxDiscountRate: 5,
);

// 시안과 같은 390x844 화면
void usePhoneSize(WidgetTester tester) {
  tester.view.physicalSize = Size(390, 844);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

// 하루카페 강남점 줄의 저장 버튼
final cafeBookmark = find.bySemanticsLabel('하루카페 강남점 저장');

// 서버 응답 조각
final defaultList = {
  'id': 1,
  'name': '기본 리스트',
  'is_default': true,
  'store_count': 0,
};
final gangnamList = {
  'id': 7,
  'name': '강남 맛집',
  'is_default': false,
  'store_count': 0,
};
final cafeJson = {
  'id': 3,
  'name': '하루카페 강남점',
  'kind': 'cafe',
  'category': '카페',
  'category_id': 4,
  'max_discount_rate': 5,
  'list_ids': [1, 7],
  'saved_at': '2026-11-30T11:00:00+09:00',
};
final flowerJson = {
  'id': 5,
  'name': '봄꽃집',
  'kind': 'shop',
  'category': '꽃집',
  'category_id': 1,
  'max_discount_rate': null,
  'list_ids': [1],
  'saved_at': '2026-11-29T18:30:00+09:00',
};

// GET /api/saved 응답
JsonMap savedJson(List<JsonMap> lists, [List<JsonMap> stores = const []]) => {
  'lists': lists,
  'stores': stores,
  'limits': {'name_length': 15, 'list_count': 20},
};

// 한글이 들어간 JSON 응답
http.Response jsonResponse(Object body, [int status = 200]) =>
    http.Response.bytes(utf8.encode(jsonEncode(body)), status);

ApiClient mockApiClient(
  Future<http.Response> Function(http.Request request) respond,
) => ApiClient(baseUrl: 'http://test', client: MockClient(respond));

// 받은 요청은 sent에 쌓고, 응답은 respond가 정한다
SavedRepository buildSavedRepository(
  List<http.Request> sent,
  Future<http.Response> Function(http.Request request) respond,
) {
  final apiClient = mockApiClient((request) {
    sent.add(request);
    return respond(request);
  });

  return SavedRepository(
    apiClient: apiClient,
    authRepository: AuthRepository(apiClient: apiClient),
  );
}

Future<void> login(
  AuthRepository authRepository, [
  String email = 'a@email.com',
]) => authRepository.login(email: email, password: 'password1234');

// 저장 API mocking. GET은 saved를 주고, 리스트 만들기는 id 9로 만들고, 이름 바꾸기는
// 보낸 이름으로 바꾸고, 지우기는 204, 담기 요청은 보낸 리스트를 그대로 돌려준다
Future<http.Response> Function(http.Request request) savedServer(
  JsonMap saved,
) =>
    (request) async => switch (request.method) {
      'GET' => jsonResponse(saved),
      'POST' => jsonResponse({
        'id': 9,
        'name': (jsonDecode(request.body) as JsonMap)['name'],
        'is_default': false,
        'store_count': 0,
      }, 201),
      'DELETE' => http.Response('', 204),
      _ when request.url.path.startsWith('/api/saved-lists/') => jsonResponse({
        for (final list in saved['lists'] as List)
          if ((list as JsonMap)['id'] ==
              int.parse(request.url.pathSegments.last))
            ...list,
        'name': (jsonDecode(request.body) as JsonMap)['name'],
      }),
      _ => jsonResponse({
        'list_ids': (jsonDecode(request.body) as JsonMap)['list_ids'],
        'saved_at': '2026-12-01T09:00:00+09:00',
      }),
    };
