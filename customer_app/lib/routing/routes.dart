import '../domain/models/point_history.dart';
import '../domain/models/store.dart';

abstract final class Routes {
  static const login = '/login';
  static const home = '/home';
  static const shop = '/shop';
  static const wallet = '/wallet';
  static const pointUseDone = '/wallet/use-done';
  static const groups = '/wallet/groups';
  static const groupNew = '/wallet/groups/new';
  static const saved = '/saved';
  static const savedLists = '/saved/lists';
  static const my = '/my';
  static const settings = '/my/settings';
  static const withdraw = '/my/withdraw';

  // 가게찾기를 그 아이콘 묶음의 업종으로 걸러서 연다
  static String shopOf(StoreKind kind) => '$shop?kind=${kind.name}';

  // 가게 상세. charge면 충전 상품 선택을 바로 띄운다
  static String store(int id, {bool charge = false}) =>
      charge ? '/shop/$id?charge=1' : '/shop/$id';

  static String charge(int storeId) => '/shop/$storeId/charge';

  static String group(int id) => '/wallet/groups/$id';

  static String groupMembers(int id) => '/wallet/groups/$id/members';

  static String groupInvite(int id) => '/wallet/groups/$id/invite';

  // 포인트 내역. 기간을 빼면 이번 달
  static String history(HistoryTab tab, [HistoryPeriod? period]) => Uri(
    path: '/wallet/history/${tab.name}',
    queryParameters: period?.toQuery(),
  ).toString();
}
