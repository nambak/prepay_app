import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:prepay_app/data/repositories/auth_repository.dart';
import 'package:prepay_app/data/repositories/saved_repository.dart';
import 'package:prepay_app/data/repositories/store_repository.dart';
import 'package:prepay_app/data/services/api_client.dart';
import 'package:prepay_app/domain/models/store.dart';
import 'package:prepay_app/ui/core/theme.dart';
import 'package:prepay_app/ui/core/tokens.dart';
import 'package:prepay_app/ui/shop/view_models/shop_view_model.dart';
import 'package:prepay_app/ui/shop/view_models/store_view_model.dart';
import 'package:prepay_app/ui/shop/widgets/category_sheet.dart';
import 'package:prepay_app/ui/shop/widgets/shop_filter_bar.dart';
import 'package:prepay_app/ui/shop/widgets/shop_screen.dart';
import 'package:prepay_app/ui/shop/widgets/store_row.dart';
import 'package:prepay_app/ui/shop/widgets/store_screen.dart';

import 'saved_fixtures.dart';

// 서버 StoreController와 같은 모양의 가게 세 곳. 카페·디저트·베이커리는 FOOD, 꽃집은 LIFE
const _cafe = {
  'id': 2,
  'name': '하루카페2',
  'kind': 'cafe',
  'category': '카페',
  'category_id': 4,
  'max_discount_rate': 20,
};
const _bakery = {
  'id': 5,
  'name': '아침베이커리',
  'kind': 'bakery',
  'category': '디저트·베이커리',
  'category_id': 2,
  'max_discount_rate': null,
};
const _flower = {
  'id': 7,
  'name': '봄꽃집',
  'kind': 'shop',
  'category': '꽃집',
  'category_id': 1,
  'max_discount_rate': null,
};

// 서버 StoreCategoryController와 같은 모양(가나다 순). 한식에는 가게가 없다
const _categoriesJson = {
  'categories': [
    {'id': 1, 'name': '꽃집', 'kind': 'shop', 'section': 'life'},
    {'id': 2, 'name': '디저트·베이커리', 'kind': 'bakery', 'section': 'food'},
    {'id': 3, 'name': '반려동물', 'kind': 'shop', 'section': 'pet'}, // 앱이 모르는 구분
    {'id': 4, 'name': '카페', 'kind': 'cafe', 'section': 'food'},
    {'id': 5, 'name': '한식', 'kind': 'food', 'section': 'food'},
  ],
};

const _storeJson = {
  'id': 2,
  'name': '하루카페2',
  'kind': 'cafe',
  'category': '브런치 카페',
  'category_id': 4,
  'address': '서울시 행복구 하늘로 12 2층',
  'phone': null,
  'charge_products': [
    {'id': 3, 'amount': 50000, 'price_won': 47500, 'discount_rate': 5},
    {'id': 4, 'amount': 100000, 'price_won': 80000, 'discount_rate': 20},
  ],
};

StoreRepository _repositoryReturning(Map<String, Object?> json) =>
    StoreRepository(apiClient: mockApiClient((_) async => jsonResponse(json)));

// 가게찾기 응답. 가게 목록과 업종 목록을 경로로 나눠 준다
StoreRepository _shopRepository({
  List<Object> stores = const [_cafe, _bakery, _flower],
  int categoriesStatus = 200,
}) => StoreRepository(
  apiClient: mockApiClient(
    (request) async => request.url.path == '/api/store-categories'
        ? jsonResponse(_categoriesJson, categoriesStatus)
        : jsonResponse({'stores': stores}),
  ),
);

// 북마크는 saved_test.dart에서 본다. 여기서는 저장 상태를 받지 않은 채로 둔다
SavedRepository _savedRepository() {
  final apiClient = ApiClient(baseUrl: 'http://test');
  return SavedRepository(
    apiClient: apiClient,
    authRepository: AuthRepository(apiClient: apiClient),
  );
}

// 가게찾기를 시안과 같은 390x844 화면에 띄운다. kind는 홈의 업종 바로가기로 열 때
Future<void> _pumpShop(
  WidgetTester tester, {
  StoreRepository? repository,
  StoreKind? kind,
}) async {
  usePhoneSize(tester);
  await tester.pumpWidget(
    MaterialApp(
      theme: appTheme,
      home: ShopScreen(
        viewModel: ShopViewModel(
          storeRepository: repository ?? _shopRepository(),
          kind: kind,
        )..load(),
        savedRepository: _savedRepository(),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

// 칩 줄의 칩
Finder _chip(String label) =>
    find.descendant(of: find.byType(ShopFilterBar), matching: find.text(label));

// 가게찾기의 업종 필터 버튼
final _filterButton = find.descendant(
  of: find.byType(ShopFilterBar),
  matching: find.byType(IconButton),
);

// 업종 선택 시트 안의 글자
Finder _inSheet(String text) =>
    find.descendant(of: find.byType(CategorySheet), matching: find.text(text));

// 칩의 눌림 상태
Matcher _selected(bool selected) =>
    isSemantics(hasSelectedState: true, isSelected: selected);

// 보이는 가게 이름. 위에서부터
List<String> _storeNames(WidgetTester tester) => [
  for (final row in tester.widgetList<StoreRow>(find.byType(StoreRow)))
    row.store.name,
];

// 가게 상세
Future<void> _pumpStore(
  WidgetTester tester,
  StoreViewModel viewModel, {
  bool openCharge = false,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      theme: appTheme,
      home: StoreScreen(
        viewModel: viewModel,
        savedRepository: _savedRepository(),
        openCharge: openCharge,
      ),
    ),
  );
  await tester.pumpAndSettle();
}

// 가게 상세 앱바와 그 안의 가게 이름
AppBar _appBar(WidgetTester tester) => tester.widget(find.byType(AppBar));
final _appBarTitle = find.descendant(
  of: find.byType(AppBar),
  matching: find.text('하루카페2'),
);

// 가게 상세 목록을 맨 위에서 offset만큼 내린 자리로 옮긴다
Future<void> _scrollStoreTo(WidgetTester tester, double offset) async {
  tester
      .state<ScrollableState>(find.byType(Scrollable).first)
      .position
      .jumpTo(offset);
  await tester.pump();
}

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('가게 목록은 할인율이 있는 가게에만 할인 배지를 보여 준다.', (tester) async {
    await _pumpShop(tester);

    expect(find.text('하루카페2'), findsOneWidget);
    expect(find.text('카페'), findsOneWidget);
    expect(find.text('최대 20%'), findsOneWidget);
    expect(find.text('아침베이커리'), findsOneWidget);
    expect(find.text('디저트·베이커리'), findsOneWidget);
    expect(find.textContaining('최대'), findsOneWidget);
  });

  testWidgets('가게 상세는 주소와 충전 상품을 보여 주고, 없는 전화는 숨긴다', (tester) async {
    // 시안과 같은 390x844 화면. 기본 800x600에서는 충전 상품이 아직 그려지지 않는다.
    tester.view.physicalSize = Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final viewModel = StoreViewModel(
      storeRepository: _repositoryReturning(_storeJson),
      storeId: 2,
    )..load();

    await tester.pumpWidget(
      MaterialApp(
        theme: appTheme,
        home: StoreScreen(
          viewModel: viewModel,
          savedRepository: _savedRepository(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('브런치 카페'), findsOneWidget);
    expect(find.text('충전하면 최대 20% 할인'), findsOneWidget);
    expect(find.text('서울시 행복구 하늘로 12 2층'), findsOneWidget);
    expect(find.text('50,000P'), findsOneWidget);
    expect(find.text('47,500원에 충전'), findsOneWidget);
    expect(find.text('5% 할인'), findsOneWidget);
    expect(find.text('20% 할인'), findsOneWidget);
    expect(find.text('복사'), findsOneWidget);
    expect(find.byType(SnackBar), findsNothing);

    await tester.tap(find.text('복사'));
    await tester.pump();
    expect(find.text('주소를 복사했어요'), findsOneWidget);

    // 그냥 열면 충전 상품 선택을 띄우지 않는다
    expect(find.text('충전 상품 선택'), findsNothing);
  });

  testWidgets('대표 사진 자리를 지나게 내리면 앱바가 흰색이 되고 가게 이름이 나온다', (tester) async {
    usePhoneSize(tester);
    tester.view.padding = FakeViewPadding(top: 50); // 상태 표시줄
    final viewModel = StoreViewModel(
      storeRepository: _repositoryReturning(_storeJson),
      storeId: 2,
    )..load();
    await _pumpStore(tester, viewModel);
    expect(_appBarTitle, findsNothing);
    expect(_appBar(tester).backgroundColor, Colors.transparent);

    // 대표 사진 자리(280)에서 상태 표시줄(50)과 앱바(56)를 뺀 174를 지나면 바뀐다
    await _scrollStoreTo(tester, 150);
    expect(_appBarTitle, findsNothing);

    await _scrollStoreTo(tester, 200);
    expect(_appBarTitle, findsOneWidget);
    expect(_appBar(tester).backgroundColor, AppColors.surface);

    await _scrollStoreTo(tester, 0);
    expect(_appBarTitle, findsNothing);
    expect(_appBar(tester).backgroundColor, Colors.transparent);
  });

  testWidgets('화면을 돌려 상태 표시줄 높이가 바뀌면 앱바를 다시 맞춘다', (tester) async {
    usePhoneSize(tester);
    tester.view.padding = FakeViewPadding(top: 50); // 상태 표시줄
    final viewModel = StoreViewModel(
      storeRepository: _repositoryReturning(_storeJson),
      storeId: 2,
    )..load();
    await _pumpStore(tester, viewModel);
    await _scrollStoreTo(tester, 200);
    expect(_appBarTitle, findsOneWidget);

    // 가로로 돌려 상태 표시줄이 없어지면 바뀌는 자리가 224로 밀려 200에서는 대표 사진 자리가 다시 보인다
    tester.view.padding = FakeViewPadding.zero;
    await tester.pump();
    expect(_appBarTitle, findsNothing);
    expect(_appBar(tester).backgroundColor, Colors.transparent);
  });

  testWidgets('충전 상품 선택을 바로 열게 하면 가게를 불러온 뒤 한 번만 띄운다', (tester) async {
    usePhoneSize(tester);
    final viewModel = StoreViewModel(
      storeRepository: _repositoryReturning(_storeJson),
      storeId: 2,
    )..load();
    await _pumpStore(tester, viewModel, openCharge: true);

    expect(find.text('충전 상품 선택'), findsOneWidget);
    expect(find.text('47,500원 결제하기'), findsOneWidget);

    // 닫으면 가게 상세가 남고, 다시 불러와도 또 띄우지 않는다
    await _tap(tester, find.byTooltip('닫기'));
    expect(find.text('충전 상품 선택'), findsNothing);
    expect(find.text('50,000P 충전하기'), findsOneWidget);
    await viewModel.load();
    await tester.pumpAndSettle();
    expect(find.text('충전 상품 선택'), findsNothing);
  });

  testWidgets('충전 상품이 없는 가게는 바로 열게 해도 띄우지 않는다', (tester) async {
    usePhoneSize(tester);
    final viewModel = StoreViewModel(
      storeRepository: _repositoryReturning({
        ..._storeJson,
        'charge_products': [],
      }),
      storeId: 2,
    )..load();
    await _pumpStore(tester, viewModel, openCharge: true);

    expect(find.text('브런치 카페'), findsOneWidget);
    expect(find.text('충전 상품 선택'), findsNothing);
  });

  testWidgets('불러오지 못했다가 다시 불러오면 그때 충전 상품 선택을 띄운다', (tester) async {
    usePhoneSize(tester);
    var calls = 0;
    final viewModel = StoreViewModel(
      storeRepository: StoreRepository(
        apiClient: mockApiClient(
          (_) async => ++calls == 1
              ? jsonResponse({'message': '오류'}, 500)
              : jsonResponse(_storeJson),
        ),
      ),
      storeId: 2,
    )..load();
    await _pumpStore(tester, viewModel, openCharge: true);
    expect(find.text('충전 상품 선택'), findsNothing);

    await _tap(tester, find.text('다시 불러오기'));

    expect(find.text('충전 상품 선택'), findsOneWidget);
  });

  test('앱이 모르는 아이콘 묶음은 일반 가게로 본다', () {
    expect(StoreKind.fromName('pet'), StoreKind.shop);
    expect(StoreKind.fromName(null), StoreKind.shop);
  });

  testWidgets('All·FOOD·LIFE 칩을 누르면 그 구분 업종의 가게만 보여 준다', (tester) async {
    await _pumpShop(tester);

    expect(tester.getSemantics(_chip('All')), _selected(true));
    expect(_storeNames(tester), ['하루카페2', '아침베이커리', '봄꽃집']);

    await _tap(tester, _chip('LIFE'));
    expect(tester.getSemantics(_chip('LIFE')), _selected(true));
    expect(tester.getSemantics(_chip('All')), _selected(false));
    expect(_storeNames(tester), ['봄꽃집']);

    await _tap(tester, _chip('FOOD'));
    expect(_storeNames(tester), ['하루카페2', '아침베이커리']);

    await _tap(tester, _chip('All'));
    expect(_storeNames(tester), ['하루카페2', '아침베이커리', '봄꽃집']);
  });

  testWidgets('거른 결과가 없으면 조건에 맞는 가게가 없다고 알려 준다', (tester) async {
    await _pumpShop(tester, repository: _shopRepository(stores: [_cafe]));

    await _tap(tester, _chip('LIFE'));

    expect(find.text('조건에 맞는 가게가 없어요'), findsOneWidget);
    expect(find.text('아직 가게가 없어요'), findsNothing);
  });

  testWidgets('업종 목록을 불러오지 못하면 다시 불러오기 버튼을 보여 준다', (tester) async {
    await _pumpShop(tester, repository: _shopRepository(categoriesStatus: 500));

    expect(find.text('가게를 불러오지 못했어요'), findsOneWidget);
    expect(find.text('다시 불러오기'), findsOneWidget);
    expect(find.byType(StoreRow), findsNothing);
  });

  test('업종 목록은 받은 순서대로 구분·아이콘 묶음과 함께 읽고, 앱이 모르는 구분의 업종은 뺀다', () async {
    final categories = await _shopRepository().getCategories();

    expect(
      [
        for (final category in categories)
          (category.name, category.section, category.kind),
      ],
      [
        ('꽃집', StoreSection.life, StoreKind.shop),
        ('디저트·베이커리', StoreSection.food, StoreKind.bakery),
        ('카페', StoreSection.food, StoreKind.cafe),
        ('한식', StoreSection.food, StoreKind.food),
      ],
    );
  });

  testWidgets('아이콘 묶음으로 열면 그 묶음의 업종을 골라 둔 채로 보여 준다', (tester) async {
    await _pumpShop(tester, kind: StoreKind.cafe);

    expect(_storeNames(tester), ['하루카페2']);
    expect(find.byTooltip('업종 필터, 1개 선택됨'), findsOneWidget);
    await _tap(tester, _filterButton);
    expect(tester.getSemantics(_inSheet('카페')), _selected(true));
  });

  testWidgets('시트에서 업종을 골라 적용하면 그 업종의 가게만 보이고, 칩 대신 필터 버튼이 눌린다', (
    tester,
  ) async {
    await _pumpShop(tester);

    await _tap(tester, _filterButton);
    expect(find.text('업종 선택'), findsOneWidget);
    // 처음에는 FOOD 탭, 업종은 두 탭에 걸쳐 고른다
    await _tap(tester, _inSheet('카페'));
    await _tap(tester, _inSheet('LIFE'));
    await _tap(tester, _inSheet('꽃집'));
    await _tap(tester, _inSheet('2개 적용하기'));

    expect(find.byType(CategorySheet), findsNothing);
    expect(_storeNames(tester), ['하루카페2', '봄꽃집']);
    expect(find.byTooltip('업종 필터, 2개 선택됨'), findsOneWidget);
    for (final label in ['All', 'FOOD', 'LIFE']) {
      expect(tester.getSemantics(_chip(label)), _selected(false));
    }
  });

  testWidgets('적용하지 않고 시트를 닫으면 적용한 업종이 그대로다', (tester) async {
    await _pumpShop(tester);
    await _tap(tester, _filterButton);
    await _tap(tester, _inSheet('카페'));
    await _tap(tester, _inSheet('1개 적용하기'));

    await _tap(tester, _filterButton);
    await _tap(tester, _inSheet('카페'));
    await tester.tapAt(Offset(195, 100)); // 시트 위 어두운 곳
    await tester.pumpAndSettle();

    expect(find.byType(CategorySheet), findsNothing);
    expect(_storeNames(tester), ['하루카페2']);
    expect(find.byTooltip('업종 필터, 1개 선택됨'), findsOneWidget);
    // 다시 열어도 적용한 업종이 골라져 있다
    await _tap(tester, _filterButton);
    expect(tester.getSemantics(_inSheet('카페')), _selected(true));
  });

  testWidgets('시트는 적용한 업종을 고른 채로 열리고, 초기화하고 적용하면 모든 가게가 보인다', (tester) async {
    await _pumpShop(tester);
    await _tap(tester, _filterButton);
    await _tap(tester, _inSheet('카페'));
    await _tap(tester, _inSheet('1개 적용하기'));
    expect(_storeNames(tester), ['하루카페2']);

    await _tap(tester, _filterButton);
    expect(tester.getSemantics(_inSheet('카페')), _selected(true));
    await _tap(tester, _inSheet('초기화'));
    await _tap(tester, _inSheet('적용하기'));

    expect(_storeNames(tester), ['하루카페2', '아침베이커리', '봄꽃집']);
    expect(tester.getSemantics(_chip('All')), _selected(true));
  });

  testWidgets('업종을 적용한 뒤 FOOD 칩을 누르면 고른 업종이 비워진다', (tester) async {
    await _pumpShop(tester);
    await _tap(tester, _filterButton);
    await _tap(tester, _inSheet('LIFE'));
    await _tap(tester, _inSheet('꽃집'));
    await _tap(tester, _inSheet('1개 적용하기'));

    await _tap(tester, _chip('FOOD'));

    expect(_storeNames(tester), ['하루카페2', '아침베이커리']);
    expect(find.byTooltip('업종 필터'), findsOneWidget);
  });

  testWidgets('LIFE 칩이 눌려 있으면 시트가 LIFE 탭으로 열리고, 적용하면 칩이 풀린다', (tester) async {
    await _pumpShop(tester);
    await _tap(tester, _chip('LIFE'));

    await _tap(tester, _filterButton);

    expect(_inSheet('꽃집'), findsOneWidget);
    expect(_inSheet('카페'), findsNothing);

    // 시트에서 적용하면 LIFE 칩 대신 고른 업종으로 거른다
    await _tap(tester, _inSheet('FOOD'));
    await _tap(tester, _inSheet('카페'));
    await _tap(tester, _inSheet('1개 적용하기'));
    expect(_storeNames(tester), ['하루카페2']);
    expect(tester.getSemantics(_chip('LIFE')), _selected(false));
  });
}
