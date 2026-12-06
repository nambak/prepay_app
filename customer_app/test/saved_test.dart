import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:prepay_app/data/repositories/auth_repository.dart';
import 'package:prepay_app/data/repositories/saved_repository.dart';
import 'package:prepay_app/data/repositories/store_repository.dart';
import 'package:prepay_app/data/services/api_client.dart';
import 'package:prepay_app/domain/models/store.dart';
import 'package:prepay_app/ui/core/icons.dart';
import 'package:prepay_app/ui/core/theme.dart';
import 'package:prepay_app/ui/core/tokens.dart';
import 'package:prepay_app/ui/shop/view_models/shop_view_model.dart';
import 'package:prepay_app/ui/shop/view_models/store_view_model.dart';
import 'package:prepay_app/ui/shop/widgets/shop_screen.dart';
import 'package:prepay_app/ui/shop/widgets/store_screen.dart';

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

// 저장 API mocking. GET은 saved를 주고, 리스트 만들기는 id 9로 만들고,
// 담기 요청은 보낸 리스트를 그대로 돌려준다
Future<http.Response> Function(http.Request request) _savedServer(
  JsonMap saved,
) =>
    (request) async => switch (request.method) {
      'GET' => _json(saved),
      'POST' => _json({
        'id': 9,
        'name': (jsonDecode(request.body) as JsonMap)['name'],
        'is_default': false,
        'store_count': 0,
      }, 201),
      _ => _json({
        'list_ids': (jsonDecode(request.body) as JsonMap)['list_ids'],
        'saved_at': '2026-12-01T09:00:00+09:00',
      }),
    };

// 가게찾기와 가게 상세. 가게는 충전 상품이 없는 하루카페 강남점 하나
StoreRepository _storeRepository() => StoreRepository(
  apiClient: _apiClient(
    (request) async => request.url.path == '/api/stores'
        ? _json({
            'stores': [_cafeJson],
          })
        : _json({
            ..._cafeJson,
            'address': null,
            'phone': null,
            'charge_products': [],
          }),
  ),
);

// 시안과 같은 390x844 화면
void _usePhoneSize(WidgetTester tester) {
  tester.view.physicalSize = Size(390, 844);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

// 가게찾기를 띄운다. 저장 상태는 화면을 열 때처럼 함께 받는다
Future<void> _pumpShop(
  WidgetTester tester,
  SavedRepository savedRepository,
) async {
  _usePhoneSize(tester);
  savedRepository.load();
  await tester.pumpWidget(
    MaterialApp(
      theme: appTheme,
      home: ShopScreen(
        viewModel: ShopViewModel(storeRepository: _storeRepository())..load(),
        savedRepository: savedRepository,
      ),
    ),
  );
  await tester.pumpAndSettle();
}

final _cafeBookmark = find.bySemanticsLabel('하루카페 강남점 저장');

// 북마크의 눌림 상태. 저장했으면 눌려 있다
Matcher _pressed(bool pressed) =>
    isSemantics(isButton: true, hasToggledState: true, isToggled: pressed);

// 시트의 리스트 줄 체크 상태
Matcher _checked(bool checked) =>
    isSemantics(hasCheckedState: true, isChecked: checked);

// 가게찾기에서 하루카페 강남점의 시트를 연다
Future<void> _openSheet(WidgetTester tester) async {
  await tester.longPress(_cafeBookmark);
  await tester.pumpAndSettle();
}

// 시트에서 이름 창을 열고 이름을 넣는다
Future<void> _typeNewList(WidgetTester tester, String name) async {
  await tester.tap(find.text('새 리스트 만들기'));
  await tester.pumpAndSettle();
  await tester.enterText(find.byType(TextField), name);
  await tester.pump();
}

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

    test('로그아웃 전에 밀려 있던 담기 요청은 다음 회원의 토큰으로 보내지 않는다', () async {
      final saving = Completer<http.Response>();
      final puts = <String>[];
      final apiClient = _apiClient((request) {
        if (request.method == 'PUT') puts.add(request.body);
        return switch (request.url.path) {
          '/api/login' => Future.value(_json({'token': '1|a'})),
          '/api/logout' => Future.value(http.Response('', 204)),
          '/api/saved' => Future.value(_json(_saved([_defaultList]))),
          _ => saving.future,
        };
      });
      final authRepository = AuthRepository(apiClient: apiClient);
      final repository = SavedRepository(
        apiClient: apiClient,
        authRepository: authRepository,
      );
      await _login(authRepository);
      await repository.load();

      // 저장 응답을 기다리는 동안 취소를 누르고, 다른 회원으로 바꾼다
      final save = repository.setLists(_cafe, {1});
      final cancel = repository.setLists(_cafe, {});
      await authRepository.logout();
      await _login(authRepository, 'b@email.com');
      saving.complete(
        _json({
          'list_ids': [1],
          'saved_at': '2026-12-01T09:00:00+09:00',
        }),
      );
      await save;
      await cancel;

      expect(puts, ['{"list_ids":[1]}']);
    });

    test('로그아웃 전에 만든 리스트는 다음 회원의 리스트에 넣지 않는다', () async {
      final creating = Completer<http.Response>();
      final apiClient = _apiClient(
        (request) => switch (request.url.path) {
          '/api/login' => Future.value(_json({'token': '1|a'})),
          '/api/logout' => Future.value(http.Response('', 204)),
          '/api/saved' => Future.value(_json(_saved([_defaultList]))),
          _ => creating.future,
        },
      );
      final authRepository = AuthRepository(apiClient: apiClient);
      final repository = SavedRepository(
        apiClient: apiClient,
        authRepository: authRepository,
      );
      await _login(authRepository);
      await repository.load();

      final create = repository.createList('데이트');
      await authRepository.logout();
      await _login(authRepository, 'b@email.com');
      await repository.load();
      creating.complete(
        _json({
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

  group('BookmarkButton', () {
    testWidgets('가게 줄의 북마크를 누르면 기본 리스트에 저장하고 알려 준다', (tester) async {
      final sent = <http.Request>[];
      final savedRepository = _repository(
        sent,
        _savedServer(_saved([_defaultList, _gangnamList])),
      );
      await _pumpShop(tester, savedRepository);
      expect(tester.getSemantics(_cafeBookmark), _pressed(false));

      await tester.tap(_cafeBookmark);
      await tester.pumpAndSettle();

      expect(tester.getSemantics(_cafeBookmark), _pressed(true));
      expect(find.text('기본 리스트에 저장했어요'), findsOneWidget);
      expect(sent.last.method, 'PUT');
      expect(sent.last.url.path, '/api/stores/3/saved');
      expect(jsonDecode(sent.last.body), {
        'list_ids': [1],
      });
    });

    testWidgets('저장한 가게의 북마크를 누르면 취소하고, 되돌리기로 원래 리스트에 다시 담는다', (tester) async {
      final sent = <http.Request>[];
      final savedRepository = _repository(
        sent,
        _savedServer(_saved([_defaultList, _gangnamList], [_cafeJson])),
      );
      await _pumpShop(tester, savedRepository);
      expect(tester.getSemantics(_cafeBookmark), _pressed(true));

      await tester.tap(_cafeBookmark);
      await tester.pumpAndSettle();
      expect(tester.getSemantics(_cafeBookmark), _pressed(false));
      expect(find.text('저장을 취소했어요'), findsOneWidget);
      expect(jsonDecode(sent.last.body), {'list_ids': []});

      await tester.tap(find.text('되돌리기'));
      await tester.pumpAndSettle();
      expect(tester.getSemantics(_cafeBookmark), _pressed(true));
      expect(jsonDecode(sent.last.body), {
        'list_ids': [1, 7],
      });
    });

    testWidgets('저장하지 못하면 되돌리고 알려 준다', (tester) async {
      final savedRepository = _repository(
        [],
        (request) async => request.method == 'GET'
            ? _json(_saved([_defaultList]))
            : _json({}, 500),
      );
      await _pumpShop(tester, savedRepository);

      await tester.tap(_cafeBookmark);
      await tester.pumpAndSettle();

      expect(tester.getSemantics(_cafeBookmark), _pressed(false));
      expect(find.text('저장하지 못했어요. 다시 해 주세요.'), findsOneWidget);
      expect(find.text('기본 리스트에 저장했어요'), findsNothing);
    });

    testWidgets('저장 상태를 받지 못하면 북마크가 흐리고, 누르면 다시 받는다', (tester) async {
      final sent = <http.Request>[];
      final savedRepository = _repository(sent, (_) async => _json({}, 500));
      await _pumpShop(tester, savedRepository);

      // 저장했는지 모르니 눌림 상태가 없다
      expect(
        tester.getSemantics(_cafeBookmark),
        isSemantics(isButton: true, hasToggledState: false),
      );
      final icon = find.descendant(
        of: _cafeBookmark,
        matching: find.byType(SvgIcon),
      );
      expect(tester.widget<SvgIcon>(icon).color, AppColors.iconMuted);

      await tester.tap(_cafeBookmark);
      await tester.pumpAndSettle();

      expect(sent.map((request) => request.method), ['GET', 'GET']);
      expect(find.text('저장한 가게를 불러오지 못했어요. 다시 해 주세요.'), findsOneWidget);
    });

    testWidgets('가게 상세에서 저장을 풀고 뒤로 가면 가게찾기 줄도 비어 있다', (tester) async {
      _usePhoneSize(tester);
      final storeRepository = _storeRepository();
      final savedRepository = _repository(
        [],
        _savedServer(_saved([_defaultList], [_cafeJson])),
      )..load();
      final shopViewModel = ShopViewModel(storeRepository: storeRepository)
        ..load();
      final storeViewModel = StoreViewModel(
        storeRepository: storeRepository,
        storeId: 3,
      )..load();
      final router = GoRouter(
        initialLocation: '/shop',
        routes: [
          GoRoute(
            path: '/shop',
            builder: (context, state) => ShopScreen(
              viewModel: shopViewModel,
              savedRepository: savedRepository,
            ),
            routes: [
              GoRoute(
                path: ':id',
                builder: (context, state) => StoreScreen(
                  viewModel: storeViewModel,
                  savedRepository: savedRepository,
                ),
              ),
            ],
          ),
        ],
      );
      addTearDown(router.dispose);

      await tester.pumpWidget(
        MaterialApp.router(theme: appTheme, routerConfig: router),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('하루카페 강남점'));
      await tester.pumpAndSettle();

      // 충전 상품이 없는 가게도 하단에 큰 북마크가 있다
      expect(tester.getSize(_cafeBookmark), Size(56, 56));
      expect(tester.getSemantics(_cafeBookmark), _pressed(true));
      await tester.tap(_cafeBookmark);
      await tester.pumpAndSettle();

      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(tester.getSemantics(_cafeBookmark), _pressed(false));
    });
  });

  group('SaveListSheet', () {
    testWidgets('북마크를 길게 누르면 지금 담긴 리스트가 체크된 시트가 열린다', (tester) async {
      final savedRepository = _repository(
        [],
        _savedServer(
          _saved(
            [
              _defaultList,
              {..._gangnamList, 'store_count': 5},
            ],
            [
              {
                ..._cafeJson,
                'list_ids': [7],
              },
            ],
          ),
        ),
      );
      await _pumpShop(tester, savedRepository);

      await _openSheet(tester);

      expect(find.text('담을 리스트'), findsOneWidget);
      expect(find.text('하루카페 강남점 · 여러 리스트에 담을 수 있어요'), findsOneWidget);
      expect(tester.getSemantics(find.text('강남 맛집')), _checked(true));
      expect(tester.getSemantics(find.text('기본 리스트')), _checked(false));
      expect(find.text('가게 5곳'), findsOneWidget);
      expect(find.text('가게 없음'), findsOneWidget);
    });

    testWidgets('시트에서 고르고 완료하면 그 리스트로 담는다', (tester) async {
      final sent = <http.Request>[];
      final savedRepository = _repository(
        sent,
        _savedServer(
          _saved(
            [_defaultList, _gangnamList],
            [
              {
                ..._cafeJson,
                'list_ids': [7],
              },
            ],
          ),
        ),
      );
      await _pumpShop(tester, savedRepository);
      await _openSheet(tester);

      await tester.tap(find.text('기본 리스트'));
      await tester.pump();
      expect(tester.getSemantics(find.text('기본 리스트')), _checked(true));
      await tester.tap(find.text('완료'));
      await tester.pumpAndSettle();

      expect(find.text('담을 리스트'), findsNothing);
      expect(sent.last.method, 'PUT');
      expect(
        (jsonDecode(sent.last.body) as JsonMap)['list_ids'],
        unorderedEquals([1, 7]),
      );
      expect(find.byType(SnackBar), findsNothing);
    });

    testWidgets('모두 풀고 완료하면 저장을 취소하고, 되돌리기로 원래 리스트에 다시 담는다', (tester) async {
      final sent = <http.Request>[];
      final savedRepository = _repository(
        sent,
        _savedServer(_saved([_defaultList, _gangnamList], [_cafeJson])),
      );
      await _pumpShop(tester, savedRepository);
      await _openSheet(tester);

      await tester.tap(find.text('기본 리스트'));
      await tester.tap(find.text('강남 맛집'));
      await tester.tap(find.text('완료'));
      await tester.pumpAndSettle();

      expect(jsonDecode(sent.last.body), {'list_ids': []});
      expect(tester.getSemantics(_cafeBookmark), _pressed(false));
      expect(find.text('저장을 취소했어요'), findsOneWidget);

      await tester.tap(find.text('되돌리기'));
      await tester.pumpAndSettle();
      expect(jsonDecode(sent.last.body), {
        'list_ids': [1, 7],
      });
    });

    testWidgets('저장 상태를 받기 전에 길게 누르면 시트 대신 먼저 받아 본다', (tester) async {
      final sent = <http.Request>[];
      final savedRepository = _repository(sent, (_) async => _json({}, 500));
      await _pumpShop(tester, savedRepository);

      await _openSheet(tester);

      expect(find.text('담을 리스트'), findsNothing);
      expect(sent.map((request) => request.method), ['GET', 'GET']);
      expect(find.text('저장한 가게를 불러오지 못했어요. 다시 해 주세요.'), findsOneWidget);
    });

    testWidgets('저장 토스트의 리스트 바꾸기로 시트가 열린다', (tester) async {
      final savedRepository = _repository(
        [],
        _savedServer(_saved([_defaultList, _gangnamList])),
      );
      await _pumpShop(tester, savedRepository);
      await tester.tap(_cafeBookmark);
      await tester.pumpAndSettle();

      await tester.tap(find.text('리스트 바꾸기'));
      await tester.pumpAndSettle();

      expect(find.text('담을 리스트'), findsOneWidget);
      expect(tester.getSemantics(find.text('기본 리스트')), _checked(true));
      expect(tester.getSemantics(find.text('강남 맛집')), _checked(false));
    });

    testWidgets('시트를 그냥 닫으면 담긴 리스트가 그대로다', (tester) async {
      final sent = <http.Request>[];
      final savedRepository = _repository(
        sent,
        _savedServer(_saved([_defaultList, _gangnamList], [_cafeJson])),
      );
      await _pumpShop(tester, savedRepository);
      await _openSheet(tester);

      await tester.tap(find.text('기본 리스트'));
      // 시트 바깥을 눌러 닫는다
      await tester.tapAt(Offset(195, 100));
      await tester.pumpAndSettle();

      expect(find.text('담을 리스트'), findsNothing);
      expect(sent.map((request) => request.method), ['GET']);
      await _openSheet(tester);
      expect(tester.getSemantics(find.text('기본 리스트')), _checked(true));
    });

    testWidgets('리스트가 상한만큼 있으면 시트에서 새로 만들 수 없다', (tester) async {
      final savedRepository = _repository(
        [],
        _savedServer(
          _saved([
            _defaultList,
            for (var id = 2; id <= 20; id++)
              {..._gangnamList, 'id': id, 'name': '리스트 $id'},
          ]),
        ),
      );
      await _pumpShop(tester, savedRepository);
      await _openSheet(tester);

      // 리스트가 많아서 아래로 밀어야 보인다
      await tester.ensureVisible(find.text('새 리스트 만들기'));
      await tester.pumpAndSettle();
      expect(find.text('리스트는 20개까지 만들 수 있어요'), findsOneWidget);
      await tester.tap(find.text('새 리스트 만들기'));
      await tester.pumpAndSettle();
      expect(find.text('새 리스트'), findsNothing);
    });

    testWidgets('시트를 연 채로 로그아웃돼도 오류 없이 비운다', (tester) async {
      final apiClient = _apiClient(_savedServer(_saved([_defaultList])));
      final authRepository = AuthRepository(apiClient: apiClient);
      final savedRepository = SavedRepository(
        apiClient: apiClient,
        authRepository: authRepository,
      );
      await _pumpShop(tester, savedRepository);
      await _openSheet(tester);

      await authRepository.logout();
      await tester.pump();

      expect(find.text('담을 리스트'), findsNothing);
    });
  });

  group('ListNameDialog', () {
    testWidgets('시트에서 새 리스트를 만들면 체크된 채로 생긴다', (tester) async {
      final sent = <http.Request>[];
      final savedRepository = _repository(
        sent,
        _savedServer(_saved([_defaultList])),
      );
      await _pumpShop(tester, savedRepository);
      await _openSheet(tester);

      await _typeNewList(tester, '강남역 점심');
      expect(find.text('새 리스트'), findsOneWidget);
      expect(find.text('6/15'), findsOneWidget);
      await tester.tap(find.text('만들기'));
      await tester.pumpAndSettle();

      expect(sent.last.method, 'POST');
      expect(jsonDecode(sent.last.body), {'name': '강남역 점심'});
      expect(find.text('새 리스트'), findsNothing);
      expect(tester.getSemantics(find.text('강남역 점심')), _checked(true));
    });

    testWidgets('같은 이름이면 창에서 알려 준다', (tester) async {
      final server = _savedServer(_saved([_defaultList, _gangnamList]));
      final savedRepository = _repository(
        [],
        (request) async =>
            request.method == 'POST' ? _json({}, 422) : await server(request),
      );
      await _pumpShop(tester, savedRepository);
      await _openSheet(tester);

      await _typeNewList(tester, '강남 맛집');
      await tester.tap(find.text('만들기'));
      await tester.pumpAndSettle();

      expect(find.text('새 리스트'), findsOneWidget);
      expect(find.text('같은 이름의 리스트가 있어요'), findsOneWidget);
    });

    testWidgets('이름은 15자까지 쓰고, 빈 이름이나 기호를 끝없이 붙인 이름은 만들 수 없다', (tester) async {
      final sent = <http.Request>[];
      final savedRepository = _repository(
        sent,
        _savedServer(_saved([_defaultList])),
      );
      await _pumpShop(tester, savedRepository);
      await _openSheet(tester);

      await _typeNewList(tester, '가' * 16);
      expect(find.text('가' * 15), findsOneWidget);
      expect(find.text('15/15'), findsOneWidget);

      await tester.enterText(find.byType(TextField), '   ');
      await tester.pump();
      await tester.tap(find.text('만들기'));
      await tester.pumpAndSettle();
      expect(find.text('새 리스트'), findsOneWidget);

      // 한 글자에 기호를 255개 붙이면 1자지만 서버 제한(255자)을 넘는다
      await tester.enterText(find.byType(TextField), 'a${'\u0301' * 255}');
      await tester.pump();
      expect(find.text('1/15'), findsOneWidget);
      await tester.tap(find.text('만들기'));
      await tester.pumpAndSettle();
      expect(find.text('새 리스트'), findsOneWidget);
      expect(sent.map((request) => request.method), ['GET']);
    });
  });
}
