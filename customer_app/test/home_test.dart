import 'package:flutter_test/flutter_test.dart';
import 'package:prepay_app/data/repositories/auth_repository.dart';
import 'package:prepay_app/data/repositories/point_repository.dart';
import 'package:prepay_app/data/repositories/store_repository.dart';
import 'package:prepay_app/data/services/api_client.dart';
import 'package:prepay_app/domain/models/store.dart';
import 'package:prepay_app/ui/home/view_models/home_view_model.dart';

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
}
