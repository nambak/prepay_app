import 'package:flutter/foundation.dart';
import 'package:go_router/go_router.dart';

import '../data/repositories/auth_repository.dart';
import '../data/repositories/group_repository.dart';
import '../data/repositories/point_repository.dart';
import '../data/repositories/saved_repository.dart';
import '../data/repositories/store_repository.dart';
import '../data/services/api_client.dart';
import '../domain/models/charge.dart';
import '../domain/models/point_history.dart';
import '../domain/models/point_use.dart';
import '../domain/models/store.dart';
import '../ui/account/view_models/login_view_model.dart';
import '../ui/account/widgets/login_screen.dart';
import '../ui/charge/view_models/charge_view_model.dart';
import '../ui/charge/widgets/charge_screen.dart';
import '../ui/core/format.dart';
import '../ui/core/widgets/view_model_scope.dart';
import '../ui/group/view_models/group_create_view_model.dart';
import '../ui/group/view_models/group_invite_view_model.dart';
import '../ui/group/view_models/group_members_view_model.dart';
import '../ui/group/view_models/group_view_model.dart';
import '../ui/group/view_models/groups_view_model.dart';
import '../ui/group/widgets/group_create_screen.dart';
import '../ui/group/widgets/group_invite_screen.dart';
import '../ui/group/widgets/group_members_screen.dart';
import '../ui/group/widgets/group_screen.dart';
import '../ui/group/widgets/groups_screen.dart';
import '../ui/home/view_models/home_view_model.dart';
import '../ui/home/widgets/home_screen.dart';
import '../ui/my/view_models/withdraw_view_model.dart';
import '../ui/my/widgets/my_screen.dart';
import '../ui/my/widgets/settings_screen.dart';
import '../ui/my/widgets/withdraw_screen.dart';
import '../ui/point_history/view_models/point_history_view_model.dart';
import '../ui/point_history/widgets/point_history_screen.dart';
import '../ui/saved/widgets/saved_lists_screen.dart';
import '../ui/saved/widgets/saved_screen.dart';
import '../ui/shop/view_models/shop_view_model.dart';
import '../ui/shop/view_models/store_view_model.dart';
import '../ui/shop/widgets/shop_screen.dart';
import '../ui/shop/widgets/store_screen.dart';
import '../ui/wallet_pay/view_models/point_use_view_model.dart';
import '../ui/wallet_pay/view_models/wallet_view_model.dart';
import '../ui/wallet_pay/widgets/point_use_done_screen.dart';
import '../ui/wallet_pay/widgets/wallet_screen.dart';
import 'routes.dart';

const _apiBaseUrl = String.fromEnvironment(
  'API_BASE_URL',
  defaultValue: 'http://127.0.0.1:8000',
);

// 모든 저장소가 같은 ApiClient를 써야 로그인 토큰이 함께 붙는다.
final _apiClient = ApiClient(baseUrl: _apiBaseUrl);
final authRepository = AuthRepository(apiClient: _apiClient);
final _pointRepository = PointRepository(apiClient: _apiClient);
final _storeRepository = StoreRepository(apiClient: _apiClient);
final _savedRepository = SavedRepository(
  apiClient: _apiClient,
  authRepository: authRepository,
);
final _groupRepository = GroupRepository(apiClient: _apiClient);

final router = GoRouter(
  initialLocation: Routes.wallet,

  // 로그인 상태가 바뀌면 redirect를 다시 확인.
  refreshListenable: authRepository,
  redirect: (context, state) {
    final atLogin = state.matchedLocation == Routes.login;
    if (!authRepository.isLoggedIn) return atLogin ? null : Routes.login;
    if (atLogin) return Routes.wallet;
    return null;
  },
  routes: [
    GoRoute(
      path: Routes.login,
      builder: (context, state) => LoginScreen(
        viewModel: LoginViewModel(authRepository: authRepository),
      ),
    ),
    GoRoute(
      path: Routes.home,
      builder: (context, state) => ViewModelScope(
        create: () {
          _savedRepository.ensureLoaded();
          return HomeViewModel(
            authRepository: authRepository,
            pointRepository: _pointRepository,
            storeRepository: _storeRepository,
          )..load();
        },
        builder: (viewModel) =>
            HomeScreen(viewModel: viewModel, savedRepository: _savedRepository),
      ),
    ),
    GoRoute(
      path: Routes.wallet,
      builder: (context, state) => ViewModelScope(
        create: () =>
            WalletViewModel(pointRepository: _pointRepository)..load(),
        builder: (viewModel) => WalletScreen(
          viewModel: viewModel,
          createPointUse: (store) => PointUseViewModel(
            pointRepository: _pointRepository,
            store: store,
          ),
        ),
      ),
      routes: [
        // 사용 완료. 영수증은 지갑 화면에서 extra로 받는다
        GoRoute(
          path: 'use-done',
          // extra는 앱을 다시 켜면 사라진다. 그때는 지갑으로 돌아간다
          redirect: (context, state) =>
              state.extra is PointUseReceipt ? null : Routes.wallet,
          builder: (context, state) =>
              PointUseDoneScreen(state.extra! as PointUseReceipt),
        ),
        // 포인트 내역. 탭을 바꾸면 경로를 바꿔치기하는데, 같은 GoRoute라서
        // 경로로 key를 줘야 view model을 새로 만든다
        GoRoute(
          path: 'history/:tab',
          builder: (context, state) => ViewModelScope(
            key: ValueKey(state.uri),
            create: () {
              final thisMonth = HistoryPeriod.monthOf(
                koreaTime(DateTime.now()),
              );
              return PointHistoryViewModel(
                pointRepository: _pointRepository,
                tab: HistoryTab.fromName(state.pathParameters['tab']),
                period: HistoryPeriod.fromQuery(
                  state.uri.queryParameters,
                  fallback: thisMonth,
                ),
                thisMonth: thisMonth,
              )..load();
            },
            builder: (viewModel) => PointHistoryScreen(viewModel: viewModel),
          ),
        ),
        // 그룹 목록. 내 가게 헤더의 '그룹'으로 들어온다
        GoRoute(
          path: 'groups',
          builder: (context, state) => ViewModelScope(
            create: () =>
                GroupsViewModel(groupRepository: _groupRepository)..load(),
            builder: (viewModel) => GroupsScreen(viewModel: viewModel),
          ),
          routes: [
            GoRoute(
              path: 'new',
              builder: (context, state) => ViewModelScope(
                create: () => GroupCreateViewModel(
                  groupRepository: _groupRepository,
                  authRepository: authRepository,
                )..loadMyName(),
                builder: (viewModel) => GroupCreateScreen(viewModel: viewModel),
              ),
            ),
            GoRoute(
              path: ':id',
              // 숫자가 아닌 id는 그룹 목록으로 돌려보낸다
              redirect: (context, state) =>
                  int.tryParse(state.pathParameters['id']!) == null
                  ? Routes.groups
                  : null,
              builder: (context, state) => ViewModelScope(
                create: () => GroupViewModel(
                  groupRepository: _groupRepository,
                  groupId: _groupId(state),
                )..load(),
                builder: (viewModel) => GroupScreen(viewModel: viewModel),
              ),
              routes: [
                GoRoute(
                  path: 'members',
                  builder: (context, state) => ViewModelScope(
                    create: () => GroupMembersViewModel(
                      groupRepository: _groupRepository,
                      groupId: _groupId(state),
                    )..load(),
                    builder: (viewModel) =>
                        GroupMembersScreen(viewModel: viewModel),
                  ),
                ),
                GoRoute(
                  path: 'invite',
                  builder: (context, state) => ViewModelScope(
                    create: () => GroupInviteViewModel(
                      groupRepository: _groupRepository,
                      groupId: _groupId(state),
                    ),
                    builder: (viewModel) =>
                        GroupInviteScreen(viewModel: viewModel),
                  ),
                ),
              ],
            ),
          ],
        ),
      ],
    ),
    GoRoute(
      path: Routes.shop,
      builder: (context, state) => ViewModelScope(
        create: () {
          // 북마크가 있는 화면을 열 때 저장 상태를 받는다. 받은 적이 있으면 다시 받지 않는다
          _savedRepository.ensureLoaded();
          return ShopViewModel(
            storeRepository: _storeRepository,
            // 모르는 묶음이 오면 거르지 않는다
            kind: StoreKind.values
                .asNameMap()[state.uri.queryParameters['kind']],
          )..load();
        },
        builder: (viewModel) =>
            ShopScreen(viewModel: viewModel, savedRepository: _savedRepository),
      ),
      routes: [
        GoRoute(
          path: ':id',
          builder: (context, state) => ViewModelScope(
            create: () {
              _savedRepository.ensureLoaded();
              return StoreViewModel(
                storeRepository: _storeRepository,
                storeId: _storeId(state),
              )..load();
            },
            builder: (viewModel) => StoreScreen(
              viewModel: viewModel,
              savedRepository: _savedRepository,
              openCharge: state.uri.queryParameters['charge'] == '1',
            ),
          ),
          routes: [
            // 충전 결제와 충전 완료. 고른 상품은 가게 상세에서 extra로 받는다.
            GoRoute(
              path: 'charge',
              // extra는 앱을 다시 켜면 사라진다. 그때는 가게 상세로 돌아간다.
              redirect: (context, state) => state.extra is ChargeOrder
                  ? null
                  : Routes.store(_storeId(state)),
              builder: (context, state) => ViewModelScope(
                create: () => ChargeViewModel(
                  pointRepository: _pointRepository,
                  order: state.extra! as ChargeOrder,
                ),
                builder: (viewModel) => ChargeScreen(viewModel: viewModel),
              ),
            ),
          ],
        ),
      ],
    ),
    GoRoute(path: Routes.my, builder: (context, state) => MyScreen()),
    GoRoute(
      path: Routes.settings,
      builder: (context, state) =>
          SettingsScreen(onLogout: authRepository.logout),
    ),
    GoRoute(
      path: Routes.withdraw,
      builder: (context, state) => ViewModelScope(
        create: () => WithdrawViewModel(
          pointRepository: _pointRepository,
          authRepository: authRepository,
        )..load(),
        builder: (viewModel) => WithdrawScreen(viewModel: viewModel),
      ),
    ),
    GoRoute(
      path: Routes.saved,
      builder: (context, state) =>
          SavedScreen(savedRepository: _savedRepository),
      routes: [
        GoRoute(
          path: 'lists',
          builder: (context, state) =>
              SavedListsScreen(savedRepository: _savedRepository),
        ),
      ],
    ),
  ],
);

// 주소의 id는 문자열이라 여기서만 숫자로 바꾼다.
int _storeId(GoRouterState state) => int.parse(state.pathParameters['id']!);

int _groupId(GoRouterState state) => int.parse(state.pathParameters['id']!);
