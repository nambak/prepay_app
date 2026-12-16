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
  new({required this._storeRepository});

  final StoreRepository _storeRepository;

  StoreSection? _section; // All이면 null

  StoreSection? get section => _section;

  List<StoreCategory> get categories => data?.categories ?? [];

  bool get filtering => _section != null;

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
  Set<int> get _filterIds => {
    for (final category in categories)
      if (category.section == _section) category.id,
  };

  // All·FOOD·LIFE 칩
  void selectSection(StoreSection? section) {
    _section = section;
    notifyListeners();
  }

  @override
  Future<ShopData> fetch() async {
    final (stores, categories) = await (
      _storeRepository.getStores(),
      _storeRepository.getCategories(),
    ).wait;
    return (stores: stores, categories: categories);
  }
}
