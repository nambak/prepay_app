import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';
import 'package:prepay_app/routing/routes.dart';
import 'package:prepay_app/ui/core/theme.dart';
import 'package:prepay_app/ui/group/view_models/group_view_model.dart';
import 'package:prepay_app/ui/group/widgets/group_screen.dart';

import 'group_fixtures.dart';
import 'saved_fixtures.dart';

// 그룹 1의 상세에서 시작한다. 그룹원 목록은 이동한 주소를 글자로 보여 준다
Future<void> _pumpGroup(
  WidgetTester tester,
  List<http.Request> sent,
  http.Response Function(http.Request) respond,
) async {
  usePhoneSize(tester);
  final viewModel = GroupViewModel(
    groupRepository: buildGroupRepository(sent, respond),
    groupId: 1,
  )..load();
  addTearDown(viewModel.dispose);

  await tester.pumpWidget(
    MaterialApp.router(
      theme: appTheme,
      routerConfig: GoRouter(
        initialLocation: Routes.group(1),
        routes: [
          GoRoute(
            path: '/wallet/groups/:id',
            builder: (context, state) => GroupScreen(viewModel: viewModel),
            routes: [
              GoRoute(
                path: 'members',
                builder: (context, state) =>
                    Scaffold(body: Text(state.uri.toString())),
              ),
            ],
          ),
        ],
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('그룹 이름과 그룹원 수, 포인트가 아직 없다는 문구를 보여 준다', (tester) async {
    final sent = <http.Request>[];
    await _pumpGroup(tester, sent, (_) => jsonResponse(teamJson));

    expect(sent.single.url.path, '/api/groups/1');
    expect(find.text('우리 팀'), findsOneWidget);
    expect(find.text('2명'), findsOneWidget);
    expect(find.text('아직 함께 쓰는 포인트가 없어요'), findsOneWidget);
  });

  testWidgets('"N명"을 누르면 그룹원 목록으로 간다', (tester) async {
    await _pumpGroup(tester, [], (_) => jsonResponse(teamJson));

    await tester.tap(find.text('2명'));
    await tester.pumpAndSettle();

    expect(find.text('/wallet/groups/1/members'), findsOneWidget);
  });

  testWidgets('불러오지 못하면 다시 불러오기를 보여 준다', (tester) async {
    var status = 500;
    await _pumpGroup(
      tester,
      [],
      (_) => status == 200 ? jsonResponse(teamJson) : http.Response('', status),
    );

    expect(find.text('그룹을 불러오지 못했어요.'), findsOneWidget);

    status = 200;
    await tester.tap(find.text('다시 불러오기'));
    await tester.pumpAndSettle();

    expect(find.text('우리 팀'), findsOneWidget);
  });
}
