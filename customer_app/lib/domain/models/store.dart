import 'dart:math';

// 업종 아이콘 묶음. 썸네일의 아이콘과 색, 홈의 업종 바로가기를 정한다. 업종 이름은 서버가 준다
enum StoreKind {
  cafe('카페'),
  food('음식점'),
  bakery('베이커리'),
  beauty('뷰티'),
  shop('일반 가게');

  const new(this.label);

  final String label; // 홈의 업종 바로가기 이름. 서버 StoreKind의 이름과 같다

  // 앱이 모르는 아이콘 묶음이 오면 일반 가게로 보여준다
  static StoreKind fromName(Object? name) => values.asNameMap()[name] ?? shop;
}

// 가게찾기의 업종 구분
enum StoreSection {
  food('FOOD'),
  life('LIFE');

  const new(this.label);

  final String label;

  // 앱이 모르는 구분이면 null
  static StoreSection? fromName(Object? name) => values.asNameMap()[name];
}

// 업종
class StoreCategory {
  const new({
    required this.id,
    required this.name,
    required this.kind,
    required this.section,
  });

  final int id;
  final String name;
  final StoreKind kind; // 아이콘 묶음. 홈의 업종 바로가기로 거를 때 쓴다
  final StoreSection section;
}

// 가게찾기 목록의 가게 한 곳
class StoreSummary {
  const new({
    required this.id,
    required this.name,
    required this.kind,
    required this.category,
    required this.categoryId,
    required this.maxDiscountRate,
  });

  final int id;
  final String name;
  final StoreKind kind;
  final String category; // 업종 이름(한식, 헤어...)
  final int categoryId; // 업종 id. 업종으로 거를 때 쓴다
  final int? maxDiscountRate; // 충전 상품 중 가장 큰 할인율(%). 충전 상품이 없으면 null
}

// 충전 상품
class ChargeProduct {
  const new({
    required this.id,
    required this.amount,
    required this.priceWon,
    required this.discountRate,
  });

  final int id;
  final int amount; // 지갑에 충전되는 포인트(P)
  final int priceWon; // 고객이 실제로 결제하는 금액(원)
  final int discountRate; // %. 서버가 소수점을 버려서 준다.
}

// 가게 상세
class StoreDetail {
  const new({
    required this.id,
    required this.name,
    required this.kind,
    required this.category,
    required this.categoryId,
    required this.address,
    required this.phone,
    required this.chargeProducts,
  });

  final int id;
  final String name;
  final StoreKind kind;
  final String category; // 업종 이름(한식, 헤어...)
  final int categoryId;
  final String? address;
  final String? phone;
  final List<ChargeProduct> chargeProducts; // 포인트가 작은 순

  int? get maxDiscountRate => chargeProducts.isEmpty
      ? null
      : chargeProducts.map((product) => product.discountRate).reduce(max);

  // 가게 목록 한 줄과 같은 모양. 북마크로 저장할 때 쓴다
  StoreSummary get summary => StoreSummary(
    id: id,
    name: name,
    kind: kind,
    category: category,
    categoryId: categoryId,
    maxDiscountRate: maxDiscountRate,
  );
}
