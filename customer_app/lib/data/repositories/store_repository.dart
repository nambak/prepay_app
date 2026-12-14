import '../../domain/models/store.dart';
import '../services/api_client.dart';

class StoreRepository {
  new({required this._apiClient});

  final ApiClient _apiClient;

  Future<List<StoreSummary>> getStores() async {
    final json = await _apiClient.getStores();
    return [
      for (final store in json['stores'] as List)
        storeSummaryFromJson(store as JsonMap),
    ];
  }

  Future<StoreDetail> getStore(int id) async =>
      _detailFromJson(await _apiClient.getStore(id));
}

// 서버 JSON(snake_case)을 앱 모델로 바꾼다. 저장한 가게 응답에도 쓴다
StoreSummary storeSummaryFromJson(JsonMap json) => StoreSummary(
  id: json['id'] as int,
  name: json['name'] as String,
  kind: StoreKind.fromName(json['kind']),
  category: json['category'] as String,
  maxDiscountRate: json['max_discount_rate'] as int?,
);

StoreDetail _detailFromJson(JsonMap json) => StoreDetail(
  id: json['id'] as int,
  name: json['name'] as String,
  kind: StoreKind.fromName(json['kind']),
  category: json['category'] as String,
  address: json['address'] as String?,
  phone: json['phone'] as String?,
  chargeProducts: [
    for (final product in json['charge_products'] as List)
      _chargeProductFromJson(product as JsonMap),
  ],
);

ChargeProduct _chargeProductFromJson(JsonMap json) => ChargeProduct(
  id: json['id'] as int,
  amount: json['amount'] as int,
  priceWon: json['price_won'] as int,
  discountRate: json['discount_rate'] as int,
);
