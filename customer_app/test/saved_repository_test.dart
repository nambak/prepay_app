import 'dart:async';
import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:prepay_app/data/repositories/auth_repository.dart';
import 'package:prepay_app/data/repositories/saved_repository.dart';
import 'package:prepay_app/data/services/api_client.dart';

import 'saved_fixtures.dart';

void main() {
  // 로그인 토큰을 키체인 대신 메모리에 둔다
  setUp(() => FlutterSecureStorage.setMockInitialValues({}));

  test('저장 응답을 앱 모델로 바꾼다', () async {
    final sent = <http.Request>[];
    final repository = buildSavedRepository(
      sent,
      (_) async => jsonResponse(
        savedJson(
          [
            {...defaultList, 'store_count': 2},
            {...gangnamList, 'store_count': 1},
          ],
          [cafeJson, flowerJson],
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
    final repository = buildSavedRepository(
      [],
      (request) async => request.method == 'GET'
          ? jsonResponse(savedJson([defaultList, gangnamList]))
          : jsonResponse({}, 500),
    );
    await repository.load();

    final saving = repository.setLists(cafe, {1});

    // 응답을 기다리지 않고 바로 바뀐다
    expect(repository.isSaved(3), isTrue);
    expect(repository.lists.first.storeCount, 1);

    await expectLater(saving, throwsA(isA<ApiException>()));
    expect(repository.isSaved(3), isFalse);
    expect(repository.lists.first.storeCount, 0);

    // 실패한 뒤에는 다시 담을 수 있다
    expect(repository.isSending(3), isFalse);
  });

  test('보내는 중에 같은 가게를 다시 담으면 요청을 보내지 않는다', () async {
    final sent = <http.Request>[];
    final saving = Completer<http.Response>();
    final server = savedServer(savedJson([defaultList, gangnamList]));
    final repository = buildSavedRepository(
      sent,
      (request) => request.method == 'PUT' ? saving.future : server(request),
    );
    await repository.load();

    final save = repository.setLists(cafe, {1});
    expect(repository.isSending(cafe.id), isTrue);
    // 응답 전에 취소를 누른다
    await repository.setLists(cafe, {});
    expect(repository.isSaved(cafe.id), isTrue);

    saving.complete(
      jsonResponse({
        'list_ids': [1],
        'saved_at': '2026-12-01T09:00:00+09:00',
      }),
    );
    await save;

    expect(
      sent.where((request) => request.method == 'PUT').map((r) => r.body),
      ['{"list_ids":[1]}'],
    );
    expect(repository.isSending(cafe.id), isFalse);
    expect(repository.isSaved(cafe.id), isTrue);
    expect(repository.lists.first.storeCount, 1);
  });

  test('새로 담은 가게는 서버가 준 시각으로 맨 앞에 온다', () async {
    final repository = buildSavedRepository(
      [],
      (request) async => request.method == 'GET'
          ? jsonResponse(
              savedJson(
                [
                  {...defaultList, 'store_count': 1},
                  gangnamList,
                ],
                [flowerJson],
              ),
            )
          : jsonResponse({
              'list_ids': [7],
              'saved_at': '2026-12-01T09:00:00+09:00',
            }),
    );
    await repository.load();

    await repository.setLists(cafe, {7});

    expect(repository.stores.map((saved) => saved.store.id), [3, 5]);
    expect(
      repository.stores.first.savedAt,
      DateTime.parse('2026-12-01T09:00:00+09:00'),
    );
    expect(repository.lists.map((list) => list.storeCount), [1, 1]);
  });

  test('로그아웃하면 비우고, 다른 회원으로 로그인하면 그 회원 것만 받는다', () async {
    final apiClient = mockApiClient(
      (request) async => switch (request.url.path) {
        '/api/login' => jsonResponse({
          'token': jsonDecode(request.body)['email'] == 'a@email.com'
              ? '1|a'
              : '2|b',
        }),
        '/api/logout' => http.Response('', 204),
        _ => jsonResponse(
          savedJson(
            [defaultList],
            [
              request.headers['Authorization'] == 'Bearer 1|a'
                  ? cafeJson
                  : flowerJson,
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

    await login(authRepository);
    await repository.load();
    expect(repository.isSaved(3), isTrue);

    await authRepository.logout();
    expect(repository.loaded, isFalse);
    expect(repository.lists, isEmpty);
    expect(repository.stores, isEmpty);

    await login(authRepository, 'b@email.com');
    expect(await repository.ensureLoaded(), isTrue);
    expect(repository.stores.map((saved) => saved.store.id), [5]);
  });

  test('로그아웃 전에 보낸 요청의 응답은 버린다', () async {
    final response = Completer<http.Response>();
    final apiClient = mockApiClient(
      (request) => switch (request.url.path) {
        '/api/login' => Future.value(jsonResponse({'token': '1|a'})),
        '/api/logout' => Future.value(http.Response('', 204)),
        _ => response.future,
      },
    );
    final authRepository = AuthRepository(apiClient: apiClient);
    final repository = SavedRepository(
      apiClient: apiClient,
      authRepository: authRepository,
    );
    await login(authRepository);

    final loading = repository.load();
    await authRepository.logout();
    response.complete(jsonResponse(savedJson([defaultList], [cafeJson])));

    expect(await loading, isFalse);
    expect(repository.loaded, isFalse);
    expect(repository.stores, isEmpty);

    // 다시 로그인하면 버린 요청을 기다리지 않고 새로 받는다
    await login(authRepository);
    expect(await repository.load(), isTrue);
  });

  test('로그아웃 전에 보낸 담기의 응답은 다음 회원이 보내는 중인 담기를 바꾸지 않는다', () async {
    final responses = [Completer<http.Response>(), Completer<http.Response>()];
    var puts = 0;
    final apiClient = mockApiClient(
      (request) => switch (request.url.path) {
        '/api/login' => Future.value(jsonResponse({'token': '1|a'})),
        '/api/logout' => Future.value(http.Response('', 204)),
        '/api/saved' => Future.value(jsonResponse(savedJson([defaultList]))),
        _ => responses[puts++].future,
      },
    );
    final authRepository = AuthRepository(apiClient: apiClient);
    final repository = SavedRepository(
      apiClient: apiClient,
      authRepository: authRepository,
    );
    await login(authRepository);
    await repository.load();

    // 앞 회원이 담는 중에 다른 회원으로 바꾸고, 같은 가게를 담는다
    final before = repository.setLists(cafe, {1});
    await authRepository.logout();
    await login(authRepository, 'b@email.com');
    await repository.load();
    final after = repository.setLists(cafe, {1});

    // 앞 회원의 실패는 버려서 예외도 없고, 다음 회원의 담기도 되돌리지 않는다
    responses[0].complete(jsonResponse({}, 500));
    await before;
    expect(repository.isSending(cafe.id), isTrue);
    expect(repository.isSaved(cafe.id), isTrue);

    responses[1].complete(
      jsonResponse({
        'list_ids': [1],
        'saved_at': '2026-12-01T09:00:00+09:00',
      }),
    );
    await after;
    expect(repository.isSending(cafe.id), isFalse);
    expect(repository.isSaved(cafe.id), isTrue);
  });

  test('로그아웃 전에 보낸 담기가 성공해도 비운 상태에 넣지 않는다', () async {
    final saving = Completer<http.Response>();
    final apiClient = mockApiClient(
      (request) => switch (request.url.path) {
        '/api/login' => Future.value(jsonResponse({'token': '1|a'})),
        '/api/logout' => Future.value(http.Response('', 204)),
        '/api/saved' => Future.value(jsonResponse(savedJson([defaultList]))),
        _ => saving.future,
      },
    );
    final authRepository = AuthRepository(apiClient: apiClient);
    final repository = SavedRepository(
      apiClient: apiClient,
      authRepository: authRepository,
    );
    await login(authRepository);
    await repository.load();

    final save = repository.setLists(cafe, {1});
    await authRepository.logout();
    saving.complete(
      jsonResponse({
        'list_ids': [1],
        'saved_at': '2026-12-01T09:00:00+09:00',
      }),
    );
    await save;

    expect(repository.isSaved(cafe.id), isFalse);
  });

  test('로그아웃 전에 만든 리스트는 다음 회원의 리스트에 넣지 않는다', () async {
    final creating = Completer<http.Response>();
    final apiClient = mockApiClient(
      (request) => switch (request.url.path) {
        '/api/login' => Future.value(jsonResponse({'token': '1|a'})),
        '/api/logout' => Future.value(http.Response('', 204)),
        '/api/saved' => Future.value(jsonResponse(savedJson([defaultList]))),
        _ => creating.future,
      },
    );
    final authRepository = AuthRepository(apiClient: apiClient);
    final repository = SavedRepository(
      apiClient: apiClient,
      authRepository: authRepository,
    );
    await login(authRepository);
    await repository.load();

    final create = repository.createList('데이트');
    await authRepository.logout();
    await login(authRepository, 'b@email.com');
    await repository.load();
    creating.complete(
      jsonResponse({
        'id': 8,
        'name': '데이트',
        'is_default': false,
        'store_count': 0,
      }, 201),
    );

    await expectLater(create, throwsStateError);
    expect(repository.lists.map((list) => list.name), ['기본 리스트']);
  });

  test('리스트를 만들거나 이름을 바꾸면 서버 응답으로 바뀐다', () async {
    final sent = <http.Request>[];
    final repository = buildSavedRepository(
      sent,
      (request) async => switch (request.method) {
        'POST' => jsonResponse({
          'id': 8,
          'name': '데이트',
          'is_default': false,
          'store_count': 0,
        }, 201),
        'PUT' => jsonResponse({...gangnamList, 'name': '강남 카페'}),
        _ => jsonResponse(savedJson([defaultList, gangnamList])),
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

  test('리스트를 지우면 그 리스트에만 있던 가게는 기본 리스트로 옮기고, 다시 받지 않는다', () async {
    final sent = <http.Request>[];
    final repository = buildSavedRepository(
      sent,
      (request) async => request.method == 'DELETE'
          ? http.Response('', 204)
          : jsonResponse(
              savedJson(
                [
                  {...defaultList, 'store_count': 1},
                  {...gangnamList, 'store_count': 2},
                ],
                [
                  cafeJson,
                  {
                    ...flowerJson,
                    'list_ids': [7],
                  },
                ],
              ),
            ),
    );
    await repository.load();

    await repository.deleteList(7);

    expect(sent.map((request) => '${request.method} ${request.url.path}'), [
      'GET /api/saved',
      'DELETE /api/saved-lists/7',
    ]);
    expect(repository.lists.map((list) => (list.id, list.storeCount)), [
      (1, 2),
    ]);
    expect(repository.listIdsOf(3), {1});
    expect(repository.listIdsOf(5), {1});
    // 옮겨도 담은 시각은 그대로라 순서가 바뀌지 않는다
    expect(repository.stores.map((saved) => saved.store.id), [3, 5]);
    expect(
      repository.stores.last.savedAt,
      DateTime.parse('2026-11-29T18:30:00+09:00'),
    );
  });

  test('담기 응답을 기다리는 동안 리스트를 지우면, 응답이 온 뒤에 지워서 가게가 기본 리스트에 있다', () async {
    final saving = Completer<http.Response>();
    final server = savedServer(savedJson([defaultList, gangnamList]));
    final repository = buildSavedRepository(
      [],
      (request) => request.method == 'PUT' ? saving.future : server(request),
    );
    await repository.load();

    final save = repository.setLists(cafe, {7});
    final delete = repository.deleteList(7);
    // 지우기가 담기 응답보다 먼저 끝날 틈을 준다
    await Future<void>.delayed(Duration.zero);
    saving.complete(
      jsonResponse({
        'list_ids': [7],
        'saved_at': '2026-12-01T09:00:00+09:00',
      }),
    );
    await save;
    await delete;

    expect(repository.listIdsOf(cafe.id), {1});
    expect(repository.lists.map((list) => (list.id, list.storeCount)), [
      (1, 1),
    ]);
  });

  test('보내는 중인 담기가 실패해도 기다리던 리스트 지우기는 끝난다', () async {
    final saving = Completer<http.Response>();
    final server = savedServer(savedJson([defaultList, gangnamList]));
    final repository = buildSavedRepository(
      [],
      (request) => request.method == 'PUT' ? saving.future : server(request),
    );
    await repository.load();

    final save = repository.setLists(cafe, {7});
    final delete = repository.deleteList(7);
    saving.complete(jsonResponse({}, 500));

    await expectLater(save, throwsA(isA<ApiException>()));
    await delete;
    expect(repository.lists.map((list) => list.id), [1]);
    expect(repository.isSaved(cafe.id), isFalse);
  });
}
