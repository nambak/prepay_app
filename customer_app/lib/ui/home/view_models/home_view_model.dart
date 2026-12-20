import '../../../data/repositories/auth_repository.dart';
import '../../../data/repositories/point_repository.dart';
import '../../../data/repositories/store_repository.dart';
import '../../../domain/models/point.dart';
import '../../../domain/models/store.dart';
import '../../core/load_view_model.dart';

// 홈에서 불러오는 것. 회원 이름, 지갑, 할인율 높은 가게, 새로 들어온 가게
typedef HomeData = ({
  String name,
  Wallet wallet,
  List<StoreSummary> topDiscount,
  List<StoreSummary> newest,
});

// 홈. 가게는 가게찾기 목록을 받아 앱이 고른다
class HomeViewModel extends LoadViewModel<HomeData> {
  new({
    required this._authRepository,
    required this._pointRepository,
    required this._storeRepository,
  });

  final AuthRepository _authRepository;
  final PointRepository _pointRepository;
  final StoreRepository _storeRepository;

  @override
  Future<HomeData> fetch() async {
    final (name, wallet, stores) = await (
      _authRepository.getName(),
      _pointRepository.getWallet(),
      _storeRepository.getStores(),
    ).wait;
    return (
      name: name,
      wallet: wallet,
      topDiscount: _topDiscount(stores),
      newest: _newest(stores),
    );
  }
}

// 최대 할인율이 높은 순서로 3곳. 같으면 가게 번호가 작은 순서. 할인 상품이 없는 가게는 뺀다
List<StoreSummary> _topDiscount(List<StoreSummary> stores) {
  int rate(StoreSummary store) => store.maxDiscountRate ?? 0;
  final discounted = [
    for (final store in stores)
      if (rate(store) > 0) store,
  ]..sort((a, b) => rate(a) == rate(b) ? a.id - b.id : rate(b) - rate(a));
  return discounted.take(3).toList();
}

// 가게 번호가 큰 순서로 2곳. 서버가 가게를 들인 날을 주지 않아서 번호로 정한다
List<StoreSummary> _newest(List<StoreSummary> stores) =>
    ([...stores]..sort((a, b) => b.id - a.id)).take(2).toList();
