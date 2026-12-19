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

  // 서버가 준 순서(가나다)대로. 앱이 모르는 구분의 업종은 FOOD·LIFE 칩에 넣을 곳이 없어서 뺀다
  Future<List<StoreCategory>> getCategories() async {
    final json = await _apiClient.getStoreCategories();
    return [
      for (final category in json['categories'] as List)
        ?_categoryFromJson(category as JsonMap),
    ];
  }
}

// 서버 JSON(snake_case)을 앱 모델로 바꾼다. 저장한 가게 응답에도 쓴다
StoreSummary storeSummaryFromJson(JsonMap json) => StoreSummary(
  id: json['id'] as int,
  name: json['name'] as String,
  kind: StoreKind.fromName(json['kind']),
  category: json['category'] as String,
  categoryId: json['category_id'] as int,
  maxDiscountRate: json['max_discount_rate'] as int?,
);

StoreDetail _detailFromJson(JsonMap json) => StoreDetail(
  id: json['id'] as int,
  name: json['name'] as String,
  kind: StoreKind.fromName(json['kind']),
  category: json['category'] as String,
  categoryId: json['category_id'] as int,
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

StoreCategory? _categoryFromJson(JsonMap json) {
  final section = StoreSection.fromName(json['section']);
  if (section == null) return null;
  return StoreCategory(
    id: json['id'] as int,
    name: json['name'] as String,
    kind: StoreKind.fromName(json['kind']),
    section: section,
  );
}
