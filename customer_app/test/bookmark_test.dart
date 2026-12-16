import 'dart:async';
import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';
import 'package:prepay_app/data/repositories/auth_repository.dart';
import 'package:prepay_app/data/repositories/saved_repository.dart';
import 'package:prepay_app/data/repositories/store_repository.dart';
import 'package:prepay_app/data/services/api_client.dart';
import 'package:prepay_app/ui/core/icons.dart';
import 'package:prepay_app/ui/core/theme.dart';
import 'package:prepay_app/ui/core/tokens.dart';
import 'package:prepay_app/ui/shop/view_models/shop_view_model.dart';
import 'package:prepay_app/ui/shop/view_models/store_view_model.dart';
import 'package:prepay_app/ui/shop/widgets/shop_screen.dart';
import 'package:prepay_app/ui/shop/widgets/store_screen.dart';

import 'saved_fixtures.dart';

// 가게찾기와 가게 상세. 가게는 충전 상품이 없는 하루카페 강남점 하나이고, 업종 목록은 비어 있다
StoreRepository _storeRepository() => StoreRepository(
  apiClient: mockApiClient(
    (request) async => switch (request.url.path) {
      '/api/stores' => jsonResponse({
        'stores': [cafeJson],
      }),
      '/api/store-categories' => jsonResponse({'categories': []}),
      _ => jsonResponse({
        ...cafeJson,
        'address': null,
        'phone': null,
        'charge_products': [],
      }),
    },
  ),
);

// 가게찾기를 띄운다. 저장 상태는 화면을 열 때처럼 함께 받는다
Future<void> _pumpShop(
  WidgetTester tester,
  SavedRepository savedRepository,
) async {
  usePhoneSize(tester);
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

// 북마크의 눌림 상태. 저장했으면 눌려 있다
Matcher _pressed(bool pressed) =>
    isSemantics(isButton: true, hasToggledState: true, isToggled: pressed);

// 시트의 리스트 줄 체크 상태
Matcher _checked(bool checked) =>
    isSemantics(hasCheckedState: true, isChecked: checked);

// 가게찾기에서 하루카페 강남점의 시트를 연다
Future<void> _openSheet(WidgetTester tester) async {
  await tester.longPress(cafeBookmark);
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

  group('BookmarkButton', () {
    testWidgets('가게 줄의 북마크를 누르면 기본 리스트에 저장하고 알려 준다', (tester) async {
      final sent = <http.Request>[];
      final savedRepository = buildSavedRepository(
        sent,
        savedServer(savedJson([defaultList, gangnamList])),
      );
      await _pumpShop(tester, savedRepository);
      expect(tester.getSemantics(cafeBookmark), _pressed(false));

      await tester.tap(cafeBookmark);
      await tester.pumpAndSettle();

      expect(tester.getSemantics(cafeBookmark), _pressed(true));
      expect(find.text('기본 리스트에 저장했어요'), findsOneWidget);
      expect(sent.last.method, 'PUT');
      expect(sent.last.url.path, '/api/stores/3/saved');
      expect(jsonDecode(sent.last.body), {
        'list_ids': [1],
      });
    });

    testWidgets('저장한 가게의 북마크를 누르면 취소하고, 되돌리기로 원래 리스트에 다시 담는다', (tester) async {
      final sent = <http.Request>[];
      final savedRepository = buildSavedRepository(
        sent,
        savedServer(savedJson([defaultList, gangnamList], [cafeJson])),
      );
      await _pumpShop(tester, savedRepository);
      expect(tester.getSemantics(cafeBookmark), _pressed(true));

      await tester.tap(cafeBookmark);
      await tester.pumpAndSettle();
      expect(tester.getSemantics(cafeBookmark), _pressed(false));
      expect(find.text('저장을 취소했어요'), findsOneWidget);
      expect(jsonDecode(sent.last.body), {'list_ids': []});

      await tester.tap(find.text('되돌리기'));
      await tester.pumpAndSettle();
      expect(tester.getSemantics(cafeBookmark), _pressed(true));
      expect(jsonDecode(sent.last.body), {
        'list_ids': [1, 7],
      });
    });

    testWidgets('저장하지 못하면 되돌리고 알려 준다', (tester) async {
      final savedRepository = buildSavedRepository(
        [],
        (request) async => request.method == 'GET'
            ? jsonResponse(savedJson([defaultList]))
            : jsonResponse({}, 500),
      );
      await _pumpShop(tester, savedRepository);

      await tester.tap(cafeBookmark);
      await tester.pumpAndSettle();

      expect(tester.getSemantics(cafeBookmark), _pressed(false));
      expect(find.text('저장하지 못했어요. 다시 해 주세요.'), findsOneWidget);
      expect(find.text('기본 리스트에 저장했어요'), findsNothing);
    });

    testWidgets('보내는 중에 북마크를 다시 누르면 보내지 않고 토스트도 그대로다', (tester) async {
      final sent = <http.Request>[];
      final saving = Completer<http.Response>();
      final server = savedServer(savedJson([defaultList, gangnamList]));
      final savedRepository = buildSavedRepository(
        sent,
        (request) => request.method == 'PUT' ? saving.future : server(request),
      );
      await _pumpShop(tester, savedRepository);

      await tester.tap(cafeBookmark);
      await tester.pumpAndSettle();
      await tester.tap(cafeBookmark);
      await tester.pumpAndSettle();

      expect(tester.getSemantics(cafeBookmark), _pressed(true));
      expect(find.text('기본 리스트에 저장했어요'), findsOneWidget);
      expect(find.text('저장을 취소했어요'), findsNothing);
      expect(sent.where((request) => request.method == 'PUT'), hasLength(1));

      saving.complete(
        jsonResponse({
          'list_ids': [1],
          'saved_at': '2026-12-01T09:00:00+09:00',
        }),
      );
      await tester.pumpAndSettle();
    });

    testWidgets('보내는 중에 되돌리기를 누르면 보내지 않고, 응답이 온 뒤 다시 되돌릴 수 있다', (tester) async {
      final sent = <http.Request>[];
      final saving = Completer<http.Response>();
      final server = savedServer(
        savedJson([defaultList, gangnamList], [cafeJson]),
      );
      final savedRepository = buildSavedRepository(
        sent,
        // 첫 담기(저장 취소)의 응답만 붙잡아 둔다
        (request) => request.method == 'PUT' && !saving.isCompleted
            ? saving.future
            : server(request),
      );
      await _pumpShop(tester, savedRepository);

      await tester.tap(cafeBookmark);
      await tester.pumpAndSettle();
      await tester.tap(find.text('되돌리기'));
      await tester.pumpAndSettle();

      expect(find.text('아직 저장하는 중이에요. 잠시 뒤에 다시 해 주세요.'), findsOneWidget);
      expect(tester.getSemantics(cafeBookmark), _pressed(false));
      expect(sent.where((request) => request.method == 'PUT'), hasLength(1));

      // 응답이 온 뒤에는 그 토스트의 되돌리기로 원래 리스트에 다시 담는다
      saving.complete(jsonResponse({'list_ids': [], 'saved_at': null}));
      await tester.pumpAndSettle();
      await tester.tap(find.text('되돌리기'));
      await tester.pumpAndSettle();

      expect(tester.getSemantics(cafeBookmark), _pressed(true));
      expect(jsonDecode(sent.last.body), {
        'list_ids': [1, 7],
      });
    });

    testWidgets('저장 상태를 받지 못하면 북마크가 흐리고, 누르면 다시 받는다', (tester) async {
      final sent = <http.Request>[];
      final savedRepository = buildSavedRepository(
        sent,
        (_) async => jsonResponse({}, 500),
      );
      await _pumpShop(tester, savedRepository);

      // 저장했는지 모르니 눌림 상태가 없다
      expect(
        tester.getSemantics(cafeBookmark),
        isSemantics(isButton: true, hasToggledState: false),
      );
      final icon = find.descendant(
        of: cafeBookmark,
        matching: find.byType(SvgIcon),
      );
      expect(tester.widget<SvgIcon>(icon).color, AppColors.iconMuted);

      await tester.tap(cafeBookmark);
      await tester.pumpAndSettle();

      expect(sent.map((request) => request.method), ['GET', 'GET']);
      expect(find.text('저장한 가게를 불러오지 못했어요. 다시 해 주세요.'), findsOneWidget);
    });

    testWidgets('가게 상세에서 저장을 풀고 뒤로 가면 가게찾기 줄도 비어 있다', (tester) async {
      usePhoneSize(tester);
      final storeRepository = _storeRepository();
      final savedRepository = buildSavedRepository(
        [],
        savedServer(savedJson([defaultList], [cafeJson])),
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
      expect(tester.getSize(cafeBookmark), Size(56, 56));
      expect(tester.getSemantics(cafeBookmark), _pressed(true));
      await tester.tap(cafeBookmark);
      await tester.pumpAndSettle();

      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(tester.getSemantics(cafeBookmark), _pressed(false));
    });
  });

  group('SaveListSheet', () {
    testWidgets('북마크를 길게 누르면 지금 담긴 리스트가 체크된 시트가 열린다', (tester) async {
      final savedRepository = buildSavedRepository(
        [],
        savedServer(
          savedJson(
            [
              defaultList,
              {...gangnamList, 'store_count': 5},
            ],
            [
              {
                ...cafeJson,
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
      final savedRepository = buildSavedRepository(
        sent,
        savedServer(
          savedJson(
            [defaultList, gangnamList],
            [
              {
                ...cafeJson,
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
      final savedRepository = buildSavedRepository(
        sent,
        savedServer(savedJson([defaultList, gangnamList], [cafeJson])),
      );
      await _pumpShop(tester, savedRepository);
      await _openSheet(tester);

      await tester.tap(find.text('기본 리스트'));
      await tester.tap(find.text('강남 맛집'));
      await tester.tap(find.text('완료'));
      await tester.pumpAndSettle();

      expect(jsonDecode(sent.last.body), {'list_ids': []});
      expect(tester.getSemantics(cafeBookmark), _pressed(false));
      expect(find.text('저장을 취소했어요'), findsOneWidget);

      await tester.tap(find.text('되돌리기'));
      await tester.pumpAndSettle();
      expect(jsonDecode(sent.last.body), {
        'list_ids': [1, 7],
      });
    });

    testWidgets('보내는 중에 시트에서 완료를 누르면 보내지 않고 아직 저장하는 중이라고 알려 준다', (
      tester,
    ) async {
      final sent = <http.Request>[];
      final saving = Completer<http.Response>();
      final server = savedServer(savedJson([defaultList, gangnamList]));
      final savedRepository = buildSavedRepository(
        sent,
        (request) => request.method == 'PUT' ? saving.future : server(request),
      );
      await _pumpShop(tester, savedRepository);

      // 저장 응답을 기다리는 동안에도 시트는 열린다
      await tester.tap(cafeBookmark);
      await tester.pumpAndSettle();
      await _openSheet(tester);
      await tester.tap(find.text('기본 리스트'));
      await tester.tap(find.text('완료'));
      await tester.pumpAndSettle();

      expect(find.text('담을 리스트'), findsNothing);
      expect(find.text('아직 저장하는 중이에요. 잠시 뒤에 다시 해 주세요.'), findsOneWidget);
      expect(tester.getSemantics(cafeBookmark), _pressed(true));
      expect(sent.where((request) => request.method == 'PUT'), hasLength(1));

      saving.complete(
        jsonResponse({
          'list_ids': [1],
          'saved_at': '2026-12-01T09:00:00+09:00',
        }),
      );
      await tester.pumpAndSettle();
    });

    testWidgets('저장 상태를 받기 전에 길게 누르면 시트 대신 먼저 받아 본다', (tester) async {
      final sent = <http.Request>[];
      final savedRepository = buildSavedRepository(
        sent,
        (_) async => jsonResponse({}, 500),
      );
      await _pumpShop(tester, savedRepository);

      await _openSheet(tester);

      expect(find.text('담을 리스트'), findsNothing);
      expect(sent.map((request) => request.method), ['GET', 'GET']);
      expect(find.text('저장한 가게를 불러오지 못했어요. 다시 해 주세요.'), findsOneWidget);
    });

    testWidgets('저장 토스트의 리스트 바꾸기로 시트가 열린다', (tester) async {
      final savedRepository = buildSavedRepository(
        [],
        savedServer(savedJson([defaultList, gangnamList])),
      );
      await _pumpShop(tester, savedRepository);
      await tester.tap(cafeBookmark);
      await tester.pumpAndSettle();

      await tester.tap(find.text('리스트 바꾸기'));
      await tester.pumpAndSettle();

      expect(find.text('담을 리스트'), findsOneWidget);
      expect(tester.getSemantics(find.text('기본 리스트')), _checked(true));
      expect(tester.getSemantics(find.text('강남 맛집')), _checked(false));
    });

    testWidgets('시트를 그냥 닫으면 담긴 리스트가 그대로다', (tester) async {
      final sent = <http.Request>[];
      final savedRepository = buildSavedRepository(
        sent,
        savedServer(savedJson([defaultList, gangnamList], [cafeJson])),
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
      final savedRepository = buildSavedRepository(
        [],
        savedServer(
          savedJson([
            defaultList,
            for (var id = 2; id <= 20; id++)
              {...gangnamList, 'id': id, 'name': '리스트 $id'},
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
      final apiClient = mockApiClient(savedServer(savedJson([defaultList])));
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
      final savedRepository = buildSavedRepository(
        sent,
        savedServer(savedJson([defaultList])),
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
      final server = savedServer(savedJson([defaultList, gangnamList]));
      final savedRepository = buildSavedRepository(
        [],
        (request) async => request.method == 'POST'
            ? jsonResponse({}, 422)
            : await server(request),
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
      final savedRepository = buildSavedRepository(
        sent,
        savedServer(savedJson([defaultList])),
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
