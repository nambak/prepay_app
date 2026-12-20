import '../../../data/repositories/store_repository.dart';
import '../../../domain/models/store.dart';
import '../../core/load_view_model.dart';

// 가게찾기에서 불러오는 것. 가게와 업종
typedef ShopData = ({
  List<StoreSummary> stores,
  List<StoreCategory> categories,
});

// 가게찾기. 가게는 받아 둔 목록에서 앱이 거른다
class ShopViewModel extends LoadViewModel<ShopData> {
  new({required this._storeRepository, this._kind});

  final StoreRepository _storeRepository;

  // 홈의 업종 바로가기로 열면 그 아이콘 묶음. 불러오면 그 묶음의 업종을 골라 둔다
  final StoreKind? _kind;

  // 거르는 조건은 한 번에 하나. 구분 칩(_section)이나 시트에서 고른 업종(_categoryIds)
  // 둘 다 비어 있으면 All
  StoreSection? _section;
  Set<int> _categoryIds = {};

  StoreSection? get section => _section;

  Set<int> get categoryIds => _categoryIds;

  List<StoreCategory> get categories => data?.categories ?? [];

  bool get filtering => _section != null || _categoryIds.isNotEmpty;

  // 보여 줄 가게. 불러오기 전에는 null
  List<StoreSummary>? get stores {
    final stores = data?.stores;
    if (stores == null || !filtering) return stores;

    final ids = _filterIds;
    return [
      for (final store in stores)
        if (ids.contains(store.categoryId)) store,
    ];
  }

  // 거를 때 남길 업종
  Set<int> get _filterIds => _section == null
      ? _categoryIds
      : {
          for (final category in categories)
            if (category.section == _section) category.id,
        };

  // All·FOOD·LIFE 칩. 시트에서 고른 업종은 비운다
  void selectSection(StoreSection? section) {
    _section = section;
    _categoryIds = {};
    notifyListeners();
  }

  // 업종 선택 시트의 적용하기. 하나도 안 골랐으면 All
  void applyCategories(Set<int> ids) {
    _section = null;
    _categoryIds = ids;
    notifyListeners();
  }

  @override
  Future<ShopData> fetch() async {
    final (stores, categories) = await (
      _storeRepository.getStores(),
      _storeRepository.getCategories(),
    ).wait;
    if (_kind != null) {
      _categoryIds = {
        for (final category in categories)
          if (category.kind == _kind) category.id,
      };
    }
    return (stores: stores, categories: categories);
  }
}
