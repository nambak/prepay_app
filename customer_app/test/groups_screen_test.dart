import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';
import 'package:prepay_app/data/repositories/group_repository.dart';
import 'package:prepay_app/data/services/api_client.dart';
import 'package:prepay_app/routing/routes.dart';
import 'package:prepay_app/ui/core/theme.dart';
import 'package:prepay_app/ui/core/tokens.dart';
import 'package:prepay_app/ui/group/group_labels.dart';
import 'package:prepay_app/ui/group/view_models/groups_view_model.dart';
import 'package:prepay_app/ui/group/widgets/group_icon.dart';
import 'package:prepay_app/ui/group/widgets/groups_screen.dart';
import 'package:prepay_app/ui/wallet_pay/widgets/wallet_header.dart';

import 'group_fixtures.dart';
import 'saved_fixtures.dart';

// 서버 흉내. 수락하면 초대가 내 그룹으로 가고, 거절하면 사라진다
// answer가 있으면 수락·거절 요청에 그 응답을 준다
http.Response Function(http.Request) _server({
  List<JsonMap> invited = const [],
  List<JsonMap> groups = const [],
  http.Response Function()? answer,
}) {
  final invitedNow = [...invited];
  final groupNow = [...groups];

  return (request) {
    if (request.method == 'GET') {
      return jsonResponse({'invited': invitedNow, 'groups': groupNow});
    }
    if (answer != null) return answer();

    final id = int.parse(request.url.pathSegments[2]);
    final invitation = invitedNow.firstWhere((group) => group['id'] == id);
    invitedNow.remove(invitation);
    if (request.method == 'PUT') {
      groupNow.insert(0, {
        ...invitation,
        'is_owner': false,
        'member_count': 2,
        'member_names': ['박서준', 'Test User'],
      });
    }
    return http.Response('', 204);
  };
}

// 그룹 목록에서 시작한다. 다른 화면은 이동한 주소를 글자로 보여 준다
Future<GoRouter> _pumpGroups(
  WidgetTester tester,
  GroupRepository repository, {
  String initialLocation = Routes.groups,
}) async {
  usePhoneSize(tester);
  final viewModel = GroupsViewModel(groupRepository: repository)..load();
  addTearDown(viewModel.dispose);

  final router = GoRouter(
    initialLocation: initialLocation,
    routes: [
      GoRoute(
        path: Routes.wallet,
        builder: (context, state) =>
            Scaffold(body: WalletHeader(groups: false)),
        routes: [
          GoRoute(
            path: 'groups',
            builder: (context, state) => GroupsScreen(viewModel: viewModel),
            routes: [
              // 그룹 만들기 흉내. 누르면 만든 그룹의 번호 7을 돌려주며 닫힌다
              GoRoute(
                path: 'new',
                builder: (context, state) => Scaffold(
                  body: TextButton(
                    onPressed: () => context.pop(7),
                    child: Text('그룹 7 만들기'),
                  ),
                ),
              ),
              GoRoute(path: ':id', builder: _location),
            ],
          ),
        ],
      ),
    ],
  );
  await tester.pumpWidget(
    MaterialApp.router(theme: appTheme, routerConfig: router),
  );
  await tester.pumpAndSettle();
  return router;
}

Widget _location(BuildContext context, GoRouterState state) =>
    Scaffold(body: Text(state.uri.toString()));

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

final _accept = find.bySemanticsLabel('주말 등산 초대 수락');
final _decline = find.bySemanticsLabel('주말 등산 초대 거절');

void main() {
  testWidgets('초대받은 그룹과 내 그룹을 나눠 보여 준다', (tester) async {
    await _pumpGroups(
      tester,
      buildGroupRepository(
        [],
        _server(invited: [hikingInvitationJson], groups: [teamJson]),
      ),
    );

    expect(find.text('활동 중인 그룹 1개'), findsOneWidget);
    expect(find.text('초대받은 그룹 1'), findsOneWidget);
    expect(find.text('주말 등산'), findsOneWidget);
    expect(find.text('동호회 · 박서준 님이 초대했어요'), findsOneWidget);
    expect(find.text('우리 팀'), findsOneWidget);
    expect(find.text('회사/팀 · 2명'), findsOneWidget);
    expect(find.text('Test User 외 1명'), findsOneWidget);
    // 머리글자 원
    expect(find.text('T'), findsOneWidget);
    expect(find.text('박'), findsOneWidget);
    // 아이콘 칸은 그룹의 색
    expect(
      tester.widget<GroupIcon>(find.byType(GroupIcon)).color.color,
      AppColors.groupLavender,
    );
    // '그룹'이 켜져 있다
    expect(
      tester.getSemantics(find.text('그룹')),
      matchesSemantics(isSelected: true, hasSelectedState: true, label: '그룹'),
    );
  });

  testWidgets('초대가 없으면 초대 영역을 숨기고, 그룹도 없으면 빈 상태를 보여 준다', (tester) async {
    await _pumpGroups(tester, buildGroupRepository([], _server()));

    expect(find.text('활동 중인 그룹 0개'), findsOneWidget);
    expect(find.textContaining('초대받은 그룹'), findsNothing);
    expect(find.text('아직 그룹이 없어요'), findsOneWidget);
    expect(find.text('그룹을 만들고 그룹원을 초대해 보세요'), findsOneWidget);
  });

  testWidgets('혼자인 그룹은 이름만, 4명을 넘으면 머리글자 원 뒤에 +N을 보여 준다', (tester) async {
    await _pumpGroups(
      tester,
      buildGroupRepository(
        [],
        _server(
          groups: [
            {
              ...teamJson,
              'member_count': 7,
              'member_names': ['김하나', '박서준', '이도윤', '최하은'],
            },
            {
              ...teamJson,
              'id': 3,
              'name': '혼자',
              // 직접 입력한 관계는 입력한 이름으로 보여 준다
              'relation': 'custom',
              'relation_label': '조기축구',
              'member_count': 1,
              'member_names': ['Test User'],
            },
          ],
        ),
      ),
    );

    expect(find.text('김하나 외 6명'), findsOneWidget);
    expect(find.text('+3'), findsOneWidget);
    expect(find.text('조기축구 · 1명'), findsOneWidget);
    expect(find.text('Test User'), findsOneWidget);
  });

  testWidgets('수락하면 초대 줄이 사라지고 내 그룹에 나온다', (tester) async {
    final sent = <http.Request>[];
    await _pumpGroups(
      tester,
      buildGroupRepository(sent, _server(invited: [hikingInvitationJson])),
    );

    await _tap(tester, _accept);

    expect(sent.map((request) => '${request.method} ${request.url.path}'), [
      'GET /api/groups',
      'PUT /api/groups/2/invitation',
      'GET /api/groups',
    ]);
    expect(find.textContaining('초대받은 그룹'), findsNothing);
    expect(find.text('동호회 · 2명'), findsOneWidget);
    expect(find.text('활동 중인 그룹 1개'), findsOneWidget);
  });

  testWidgets('거절하면 초대 줄이 사라진다', (tester) async {
    final sent = <http.Request>[];
    await _pumpGroups(
      tester,
      buildGroupRepository(sent, _server(invited: [hikingInvitationJson])),
    );

    await _tap(tester, _decline);

    expect(sent[1].method, 'DELETE');
    expect(sent[1].url.path, '/api/groups/2/invitation');
    expect(find.text('주말 등산'), findsNothing);
    expect(find.text('아직 그룹이 없어요'), findsOneWidget);
  });

  testWidgets('수락이나 거절이 실패하면 문구를 보여 주고 목록을 다시 불러온다', (tester) async {
    final sent = <http.Request>[];
    await _pumpGroups(
      tester,
      buildGroupRepository(
        sent,
        _server(
          invited: [hikingInvitationJson],
          answer: () => http.Response('', 500),
        ),
      ),
    );

    await _tap(tester, _accept);
    expect(find.text('수락하지 못했어요. 다시 해 주세요'), findsOneWidget);
    expect(find.text('주말 등산'), findsOneWidget);

    await _tap(tester, _decline);
    expect(find.text('거절하지 못했어요. 다시 해 주세요'), findsOneWidget);
    // 그사이 초대가 사라졌을 수 있어서 실패해도 다시 불러온다
    expect(sent.map((request) => request.method), [
      'GET',
      'PUT',
      'GET',
      'DELETE',
      'GET',
    ]);
  });

  testWidgets('보내는 동안에는 수락과 거절을 다시 누를 수 없다', (tester) async {
    final sent = <http.Request>[];
    final answer = Completer<http.Response>();
    final repository = GroupRepository(
      apiClient: mockApiClient((request) {
        sent.add(request);
        return request.method == 'GET'
            ? Future.value(
                jsonResponse({
                  'invited': [hikingInvitationJson],
                  'groups': <Object>[],
                }),
              )
            : answer.future;
      }),
    );
    await _pumpGroups(tester, repository);

    await tester.tap(_accept);
    await tester.pump();
    await tester.tap(_accept, warnIfMissed: false);
    await tester.tap(_decline, warnIfMissed: false);
    await tester.pump();

    expect(sent.where((request) => request.method != 'GET'), hasLength(1));

    answer.complete(http.Response('', 204));
    await tester.pumpAndSettle();
  });

  testWidgets('불러오지 못하면 다시 불러오기를 보여 준다', (tester) async {
    var fail = true;
    await _pumpGroups(
      tester,
      buildGroupRepository(
        [],
        (request) => fail
            ? http.Response('', 500)
            : _server(groups: [teamJson])(request),
      ),
    );

    expect(find.text('그룹을 불러오지 못했어요.'), findsOneWidget);
    // 불러오지 못해도 '즐겨찾는 가게'로 돌아갈 수 있다
    expect(find.text('즐겨찾는 가게'), findsOneWidget);

    fail = false;
    await _tap(tester, find.text('다시 불러오기'));
    expect(find.text('우리 팀'), findsOneWidget);
  });

  testWidgets('그룹 카드를 누르면 그 그룹으로 가고, 그룹을 만들면 만든 그룹으로 간다', (tester) async {
    final sent = <http.Request>[];
    final router = await _pumpGroups(
      tester,
      buildGroupRepository(sent, _server(groups: [teamJson])),
    );

    await _tap(tester, find.text('우리 팀'));
    expect(find.text('/wallet/groups/1'), findsOneWidget);

    // 돌아오면 목록을 다시 불러온다
    router.pop();
    await tester.pumpAndSettle();
    expect(sent, hasLength(2));

    await _tap(tester, find.text('그룹 만들기'));
    // 만들기가 그룹 번호를 돌려주면 목록을 다시 불러오고 그 그룹을 연다
    await _tap(tester, find.text('그룹 7 만들기'));
    expect(sent, hasLength(3));
    expect(find.text('/wallet/groups/7'), findsOneWidget);
  });

  testWidgets('헤더로 내 가게와 그룹 목록을 오간다', (tester) async {
    await _pumpGroups(
      tester,
      buildGroupRepository([], _server(groups: [teamJson])),
      initialLocation: Routes.wallet,
    );
    expect(find.text('우리 팀'), findsNothing);

    await _tap(tester, find.text('그룹'));
    expect(find.text('우리 팀'), findsOneWidget);

    await _tap(tester, find.text('즐겨찾는 가게').last);
    expect(find.text('우리 팀'), findsNothing);
  });

  testWidgets('글자를 3.1배로 키워도 그룹 목록은 넘치지 않는다', (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 3.1;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await _pumpGroups(
      tester,
      buildGroupRepository(
        [],
        _server(
          invited: [hikingInvitationJson],
          groups: [
            {
              ...teamJson,
              'member_count': 7,
              'member_names': ['김하나', '박서준', '이도윤', '최하은'],
            },
          ],
        ),
      ),
    );

    expect(tester.takeException(), isNull);
  });
}
