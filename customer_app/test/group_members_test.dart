import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';
import 'package:prepay_app/data/repositories/group_repository.dart';
import 'package:prepay_app/data/services/api_client.dart';
import 'package:prepay_app/routing/routes.dart';
import 'package:prepay_app/ui/core/theme.dart';
import 'package:prepay_app/ui/core/widgets/primary_button.dart';
import 'package:prepay_app/ui/group/view_models/group_invite_view_model.dart';
import 'package:prepay_app/ui/group/view_models/group_members_view_model.dart';
import 'package:prepay_app/ui/group/widgets/group_invite_screen.dart';
import 'package:prepay_app/ui/group/widgets/group_members_screen.dart';
import 'package:prepay_app/ui/group/widgets/member_row.dart';

import 'saved_fixtures.dart';

// 서버 GroupMemberResource와 같은 모양. 초대 중인 회원은 서버가 이름과 번호를 가려서 준다
const _me = {
  'id': 1,
  'name': 'Test User',
  'phone': '010-1234-5678',
  'is_owner': true,
  'is_me': true,
  'joined': true,
};
const _seojun = {
  'id': 2,
  'name': '박서준',
  'phone': '010-1111-2222',
  'is_owner': false,
  'is_me': false,
  'joined': true,
};
const _doyun = {
  'id': 3,
  'name': '이*윤',
  'phone': '010-****-4444',
  'is_owner': false,
  'is_me': false,
  'joined': false,
};
const _haeun = {
  'id': 4,
  'name': '최*은',
  'phone': '010-****-6666',
  'is_owner': false,
  'is_me': false,
  'joined': false,
};

// 회원 찾기 응답. 박서준은 이미 그룹원이라 초대할 수 없다
const _found = [
  {'id': 2, 'name': '박*준', 'phone': '010-****-2222', 'invitable': false},
  {'id': 4, 'name': '최*은', 'phone': '010-****-6666', 'invitable': true},
];

// 서버 흉내. 초대하면 최하은이 초대 중인 회원으로 들어간다
// invite가 있으면 초대 요청에 그 응답을 준다
Future<http.Response> Function(http.Request) _server({
  List<JsonMap> members = const [_me, _seojun, _doyun],
  Future<http.Response> Function()? invite,
}) {
  final membersNow = [...members];

  return (request) async {
    if (request.url.path == '/api/users/search') {
      return jsonResponse({'users': _found});
    }
    if (request.method == 'GET') return jsonResponse({'members': membersNow});
    if (invite != null) return invite();

    membersNow.add(_haeun);
    return http.Response('', 204);
  };
}

// 그룹 1의 그룹원 목록에서 시작한다. 보낸 요청은 sent에 쌓인다
Future<void> _pumpMembers(
  WidgetTester tester,
  List<http.Request> sent,
  Future<http.Response> Function(http.Request) respond,
) async {
  usePhoneSize(tester);
  final repository = GroupRepository(
    apiClient: mockApiClient((request) {
      sent.add(request);
      return respond(request);
    }),
  );
  final viewModel = GroupMembersViewModel(
    groupRepository: repository,
    groupId: 1,
  )..load();
  final inviteViewModel = GroupInviteViewModel(
    groupRepository: repository,
    groupId: 1,
  );
  addTearDown(viewModel.dispose);
  addTearDown(inviteViewModel.dispose);

  await tester.pumpWidget(
    MaterialApp.router(
      theme: appTheme,
      routerConfig: GoRouter(
        initialLocation: Routes.groupMembers(1),
        routes: [
          GoRoute(
            path: '/wallet/groups/:id/members',
            builder: (context, state) =>
                GroupMembersScreen(viewModel: viewModel),
          ),
          GoRoute(
            path: '/wallet/groups/:id/invite',
            builder: (context, state) =>
                GroupInviteScreen(viewModel: inviteViewModel),
          ),
        ],
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

// 초대 화면을 열고 번호 전체로 회원을 찾는다
Future<void> _openInviteAndSearch(WidgetTester tester) async {
  await _tap(tester, find.text('초대'));
  await tester.enterText(
    find.widgetWithText(TextField, '전화번호 전체 또는 뒤 4자리'),
    '01055556666',
  );
  await tester.pumpAndSettle();
  await _tap(tester, find.text('회원 찾기'));
}

// 초대 화면의 하단 버튼
PrimaryButton _inviteButton(WidgetTester tester) =>
    tester.widget(find.byType(PrimaryButton));

const _agree = '그룹 내용과 유의사항을 확인했어요 (필수)';

void main() {
  testWidgets('그룹원과 초대 중인 회원을 나눠 보여 준다', (tester) async {
    final sent = <http.Request>[];
    await _pumpMembers(tester, sent, _server());

    expect(sent.single.url.path, '/api/groups/1/members');
    // 초대 중인 회원은 그룹원 수에 세지 않는다
    expect(find.text('활동 그룹원 2'), findsOneWidget);
    expect(find.text('그룹장 1명 · 그룹원 1명'), findsOneWidget);

    expect(find.text('Test User'), findsOneWidget);
    expect(find.text('010-1234-5678'), findsOneWidget);
    expect(find.text('나'), findsOneWidget);
    expect(find.text('그룹장'), findsOneWidget);

    expect(find.text('박서준'), findsOneWidget);
    expect(find.text('이*윤'), findsOneWidget);
    expect(find.text('010-****-4444'), findsOneWidget);
    expect(find.text('초대 보냄'), findsOneWidget);
  });

  testWidgets('번호가 없는 회원은 번호 줄이 없다', (tester) async {
    await _pumpMembers(
      tester,
      [],
      _server(
        members: [
          _me,
          {..._seojun, 'phone': null},
        ],
      ),
    );

    expect(find.text('박서준'), findsOneWidget);
    expect(find.text('010-1111-2222'), findsNothing);
    expect(find.text(''), findsNothing);
    expect(find.text('null'), findsNothing);
  });

  testWidgets('그룹장에게만 "초대"가 보인다', (tester) async {
    await _pumpMembers(
      tester,
      [],
      _server(
        members: [
          {..._seojun, 'is_owner': true},
          {..._me, 'is_owner': false},
        ],
      ),
    );
    expect(find.text('초대'), findsNothing);
    // 그룹장 표시는 내 줄이 아니라 그룹장 줄에 붙는다
    expect(
      find.descendant(
        of: find.widgetWithText(MemberRow, '박서준'),
        matching: find.text('그룹장'),
      ),
      findsOneWidget,
    );

    await _pumpMembers(tester, [], _server());
    expect(find.text('초대'), findsOneWidget);
  });

  testWidgets('초대 화면에서 이미 그룹원이거나 초대한 회원은 고를 수 없다', (tester) async {
    final sent = <http.Request>[];
    await _pumpMembers(tester, sent, _server());
    await _openInviteAndSearch(tester);

    // 그룹을 알려 줘야 서버가 초대할 수 있는지 알려 준다
    expect(jsonDecode(sent.last.body), {'phone': '01055556666', 'group_id': 1});
    expect(find.text('이미 그룹원이거나 초대한 회원이에요'), findsOneWidget);
    expect(find.text('010-****-6666'), findsOneWidget);

    await _tap(tester, find.text('박*준'));
    expect(find.bySemanticsLabel('박*준 선택 빼기'), findsNothing);

    await _tap(tester, find.text('최*은'));
    expect(find.bySemanticsLabel('최*은 선택 빼기'), findsOneWidget);
  });

  testWidgets('한 명도 고르지 않았거나 동의하지 않으면 초대할 수 없다', (tester) async {
    await _pumpMembers(tester, [], _server());
    await _openInviteAndSearch(tester);

    expect(find.text('그룹원 초대'), findsOneWidget);
    expect(_inviteButton(tester).label, '초대하기');
    expect(_inviteButton(tester).onPressed, isNull);

    // 동의만 해서는 초대할 수 없다
    await _tap(tester, find.text(_agree));
    expect(_inviteButton(tester).onPressed, isNull);

    await _tap(tester, find.text('최*은'));
    expect(_inviteButton(tester).label, '1명 초대하기');
    expect(_inviteButton(tester).onPressed, isNotNull);

    // 고르기만 해서도 초대할 수 없다
    await _tap(tester, find.text(_agree));
    expect(_inviteButton(tester).onPressed, isNull);
  });

  testWidgets('초대하면 고른 회원 번호를 보내고, 그룹원 목록으로 돌아와 다시 불러온다', (tester) async {
    final sent = <http.Request>[];
    await _pumpMembers(tester, sent, _server());
    await _openInviteAndSearch(tester);
    await _tap(tester, find.text('최*은'));
    await _tap(tester, find.text(_agree));
    sent.clear();

    await _tap(tester, find.text('1명 초대하기'));

    expect(sent.first.method, 'POST');
    expect(sent.first.url.path, '/api/groups/1/invitations');
    expect(jsonDecode(sent.first.body), {
      'invitee_ids': [4],
    });
    expect(sent.last.url.path, '/api/groups/1/members');
    expect(sent, hasLength(2));

    expect(find.text('활동 그룹원 2'), findsOneWidget);
    expect(find.text('최*은'), findsOneWidget);
    expect(find.text('초대 보냄'), findsNWidgets(2));
  });

  testWidgets('초대한 뒤 다시 불러오지 못하면 알리고, 다시 불러올 수 있다', (tester) async {
    final server = _server();
    var failing = false;
    await _pumpMembers(tester, [], (request) async {
      if (failing && request.method == 'GET') return http.Response('', 500);
      return server(request);
    });
    await _openInviteAndSearch(tester);
    await _tap(tester, find.text('최*은'));
    await _tap(tester, find.text(_agree));

    failing = true;
    await _tap(tester, find.text('1명 초대하기'));

    // 목록은 초대하기 전 그대로 남는다
    expect(find.text('그룹원을 새로 불러오지 못했어요.'), findsOneWidget);
    expect(find.text('활동 그룹원 2'), findsOneWidget);
    expect(find.text('최*은'), findsNothing);

    failing = false;
    await _tap(tester, find.text('다시 불러오기'));

    expect(find.text('그룹원을 새로 불러오지 못했어요.'), findsNothing);
    expect(find.text('최*은'), findsOneWidget);
  });

  testWidgets('초대 화면에서 그냥 돌아오면 다시 불러오지 않는다', (tester) async {
    final sent = <http.Request>[];
    await _pumpMembers(tester, sent, _server());
    await _tap(tester, find.text('초대'));

    await tester.pageBack();
    await tester.pumpAndSettle();

    expect(find.text('활동 그룹원 2'), findsOneWidget);
    expect(sent, hasLength(1));
  });

  testWidgets('초대가 실패하면 문구를 보여 주고 화면에 머문다', (tester) async {
    await _pumpMembers(
      tester,
      [],
      _server(invite: () async => http.Response('', 500)),
    );
    await _openInviteAndSearch(tester);
    await _tap(tester, find.text('최*은'));
    await _tap(tester, find.text(_agree));

    await _tap(tester, find.text('1명 초대하기'));

    expect(find.text('초대하지 못했어요. 다시 해 주세요'), findsOneWidget);
    expect(find.text('그룹원 초대'), findsOneWidget);
    // 고른 회원이 남아 있어 다시 보낼 수 있다
    expect(_inviteButton(tester).onPressed, isNotNull);
  });

  testWidgets('보내는 동안에는 다시 누를 수 없고 화면을 닫지 않는다', (tester) async {
    final sent = <http.Request>[];
    final response = Completer<http.Response>();
    await _pumpMembers(tester, sent, _server(invite: () => response.future));
    await _openInviteAndSearch(tester);
    await _tap(tester, find.text('최*은'));
    await _tap(tester, find.text(_agree));
    sent.clear();

    // 버튼이 막히기 전에 두 번 눌러도 한 번만 보낸다
    final press = _inviteButton(tester).onPressed!;
    press();
    press();
    await tester.pump();

    expect(sent, hasLength(1));
    expect(_inviteButton(tester).loading, isTrue);

    await tester.binding.handlePopRoute();
    await tester.pump();
    expect(find.text('그룹원 초대'), findsOneWidget);

    response.complete(http.Response('', 204));
    await tester.pumpAndSettle();
    expect(find.text('활동 그룹원 2'), findsOneWidget);
  });

  testWidgets('글자를 3.1배로 키워도 그룹원 목록은 넘치지 않는다', (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 3.1;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await _pumpMembers(tester, [], _server());

    expect(tester.takeException(), isNull);
  });
}
