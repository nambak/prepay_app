import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:prepay_app/data/repositories/auth_repository.dart';
import 'package:prepay_app/data/repositories/point_repository.dart';
import 'package:prepay_app/data/repositories/saved_repository.dart';
import 'package:prepay_app/data/repositories/store_repository.dart';
import 'package:prepay_app/data/services/api_client.dart';
import 'package:prepay_app/domain/models/store.dart';
import 'package:prepay_app/routing/routes.dart';
import 'package:prepay_app/ui/core/theme.dart';
import 'package:prepay_app/ui/home/view_models/home_view_model.dart';
import 'package:prepay_app/ui/home/widgets/home_screen.dart';

import 'saved_fixtures.dart';

// 서버 WalletController와 같은 모양. 이용 중인 가게 두 곳
const _walletJson = {
  'charge': 320000,
  'shared': 150000,
  'service': 30000,
  'saved_won': 32500,
  'stores': [
    {
      'id': 1,
      'name': '행복식당 1',
      'kind': 'food',
      'visit_count': 12,
      'saved_won': 8400,
      'items': [
        {'type': 'charge', 'amount': 150000, 'days_left': null},
      ],
    },
    {
      'id': 2,
      'name': '하루카페2',
      'kind': 'cafe',
      'visit_count': 3,
      'saved_won': 2500,
      'items': [
        {'type': 'charge', 'amount': 100000, 'days_left': null},
      ],
    },
  ],
};

// 가게찾기 목록의 한 줄. 이름은 '가게 {id}'
JsonMap _store(int id, int? rate) => {
  'id': id,
  'name': '가게 $id',
  'kind': 'food',
  'category': '한식',
  'category_id': 1,
  'max_discount_rate': rate,
};

// 홈 화면이 호출하는 API. 경로로 나눠 준다
ApiClient _homeApi({List<JsonMap> stores = const [], int walletStatus = 200}) =>
    mockApiClient(
      (request) async => switch (request.url.path) {
        '/api/user' => jsonResponse({
          'id': 1,
          'name': '김하나',
          'email': 'a@email.com',
        }),
        '/api/wallet' => jsonResponse(_walletJson, walletStatus),
        _ => jsonResponse({'stores': stores}),
      },
    );

HomeViewModel _viewModel(ApiClient apiClient) => HomeViewModel(
  authRepository: AuthRepository(apiClient: apiClient),
  pointRepository: PointRepository(apiClient: apiClient),
  storeRepository: StoreRepository(apiClient: apiClient),
);

// 가게찾기 목록을 주고 홈을 불러온다
Future<HomeData> _load(List<JsonMap> stores) async {
  final viewModel = _viewModel(_homeApi(stores: stores));
  await viewModel.load();
  return viewModel.data!;
}

// 고른 가게의 번호
List<int> _ids(List<StoreSummary> stores) => [
  for (final store in stores) store.id,
];

// 홈을 390x844 화면에 띄운다. 홈에서 이동하는 화면은 진짜 대신 이동한 주소를 글자로 보여 주는 화면을 둔다
Future<GoRouter> _pumpHome(
  WidgetTester tester, {
  List<JsonMap> stores = const [],
  int walletStatus = 200,
}) async {
  usePhoneSize(tester);
  final apiClient = _homeApi(stores: stores, walletStatus: walletStatus);
  final viewModel = _viewModel(apiClient)..load();
  // 북마크는 bookmark_test.dart에서 본다. 여기서는 저장 상태를 받지 않은 채로 둔다
  final savedRepository = SavedRepository(
    apiClient: apiClient,
    authRepository: AuthRepository(apiClient: apiClient),
  );
  final router = GoRouter(
    initialLocation: Routes.home,
    routes: [
      GoRoute(
        path: Routes.home,
        builder: (context, state) =>
            HomeScreen(viewModel: viewModel, savedRepository: savedRepository),
      ),
      GoRoute(
        path: Routes.shop,
        builder: _location,
        routes: [GoRoute(path: ':id', builder: _location)],
      ),
      GoRoute(path: Routes.wallet, builder: _location),
    ],
  );
  await tester.pumpWidget(
    MaterialApp.router(theme: appTheme, routerConfig: router),
  );
  await tester.pumpAndSettle();
  return router;
}

// 진짜 화면 대신 두는 화면. 이동한 주소를 글자로 보여 준다
Widget _location(BuildContext context, GoRouterState state) =>
    Text(state.uri.toString());

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

void main() {
  test('홈은 회원 이름과 지갑을 함께 불러온다', () async {
    final data = await _load([]);

    expect(data.name, '김하나');
    expect(data.wallet.total, 500000);
    expect(data.wallet.stores.length, 2);
  });

  test('할인율 높은 가게는 높은 순서로 3곳까지 고르고, 할인율이 같으면 가게 번호가 작은 가게가 먼저다', () async {
    final data = await _load([
      _store(4, 30),
      _store(1, 10),
      _store(2, 30),
      _store(5, 20),
    ]);

    expect(_ids(data.topDiscount), [2, 4, 5]);
  });

  test('할인 상품이 없는 가게는 할인율 높은 가게에 넣지 않는다', () async {
    final data = await _load([_store(3, null), _store(6, 0), _store(1, 10)]);

    expect(_ids(data.topDiscount), [1]);
  });

  test('새로 들어온 가게는 가게 번호가 큰 순서로 2곳이다', () async {
    final data = await _load([
      _store(4, null),
      _store(1, 10),
      _store(6, null),
      _store(2, 30),
    ]);

    expect(_ids(data.newest), [6, 4]);
  });

  testWidgets('포인트 카드는 회원 이름, 쓸 수 있는 포인트, 이용 중인 가게 수와 아낀 금액을 보여 준다', (
    tester,
  ) async {
    await _pumpHome(tester);

    expect(find.text('김하나 님의 포인트'), findsOneWidget);
    expect(find.text('500,000'), findsOneWidget);
    expect(find.text('가게 2곳에서 32,500원 아꼈어요'), findsOneWidget);
  });

  testWidgets('할인율 높은 가게는 순위 숫자를 붙이고, 새로 들어온 가게는 숫자 없이 보여 준다', (tester) async {
    await _pumpHome(
      tester,
      stores: [_store(1, 10), _store(2, 30), _store(3, null)],
    );

    expect(find.text('할인율 높은 가성비 가게'), findsOneWidget);
    expect(find.text('충전할 때 가장 많이 아낄 수 있어요'), findsOneWidget);
    expect(find.text('새로 들어온 가게'), findsOneWidget);
    // 할인율 높은 가게는 두 곳이라 순위도 둘
    expect(find.text('1'), findsOneWidget);
    expect(find.text('2'), findsOneWidget);
    expect(find.text('3'), findsNothing);
    // 화면 읽기 프로그램에서는 '1위'처럼 읽힌다
    expect(find.bySemanticsLabel('1위'), findsOneWidget);
    expect(find.bySemanticsLabel('2위'), findsOneWidget);
  });

  testWidgets('보여 줄 가게가 없으면 할인율 높은 가게와 새로 들어온 가게를 숨긴다', (tester) async {
    await _pumpHome(tester);

    expect(find.text('할인율 높은 가성비 가게'), findsNothing);
    expect(find.text('새로 들어온 가게'), findsNothing);
    expect(find.text('[운영사명] 사업자 정보'), findsOneWidget);
  });

  testWidgets('불러오지 못하면 다시 불러오기 버튼을 보여 준다', (tester) async {
    await _pumpHome(tester, walletStatus: 500);

    expect(find.text('홈을 불러오지 못했어요'), findsOneWidget);
    expect(find.text('다시 불러오기'), findsOneWidget);
  });

  testWidgets('업종 바로가기를 누르면 가게찾기를 그 묶음으로 걸러서 열고, 전체는 거르지 않고 연다', (
    tester,
  ) async {
    final router = await _pumpHome(tester);

    const shortcuts = {
      '카페': '/shop?kind=cafe',
      '음식점': '/shop?kind=food',
      '베이커리': '/shop?kind=bakery',
      '뷰티': '/shop?kind=beauty',
      '일반 가게': '/shop?kind=shop',
      '전체': '/shop',
    };
    for (final MapEntry(key: label, value: location) in shortcuts.entries) {
      router.go(Routes.home);
      await tester.pumpAndSettle();
      await _tap(tester, find.text(label));
      expect(find.text(location), findsOneWidget, reason: label);
    }
  });

  testWidgets('포인트 카드를 누르면 내 가게로, 가게 줄을 누르면 가게 상세로 간다', (tester) async {
    final router = await _pumpHome(tester, stores: [_store(2, 30)]);

    await _tap(tester, find.text('김하나 님의 포인트'));
    expect(find.text('/wallet'), findsOneWidget);

    router.go(Routes.home);
    await tester.pumpAndSettle();
    await _tap(tester, find.text('가게 2').first);
    expect(find.text('/shop/2'), findsOneWidget);
  });
}
