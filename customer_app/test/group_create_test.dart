import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';
import 'package:prepay_app/data/repositories/auth_repository.dart';
import 'package:prepay_app/data/repositories/group_repository.dart';
import 'package:prepay_app/ui/core/theme.dart';
import 'package:prepay_app/ui/core/tokens.dart';
import 'package:prepay_app/ui/core/widgets/primary_button.dart';
import 'package:prepay_app/ui/group/group_labels.dart';
import 'package:prepay_app/ui/group/view_models/group_create_view_model.dart';
import 'package:prepay_app/ui/group/widgets/group_create_screen.dart';
import 'package:prepay_app/ui/group/widgets/group_icon.dart';

import 'group_fixtures.dart';
import 'saved_fixtures.dart';

// 서버 UserSearchController가 주는 모양. 이름과 번호는 서버가 가려서 준다
const _seojun = {'id': 11, 'name': '박*준', 'phone': '010-****-2222'};
const _doyun = {'id': 12, 'name': '이*윤', 'phone': '010-****-4444'};

// 서버 흉내. 회원 찾기는 search가 정하고, 만들기는 create가 정한다
Future<http.Response> Function(http.Request) _server({
  http.Response Function(http.Request)? search,
  http.Response Function()? create,
}) =>
    (request) async => switch (request.url.path) {
      '/api/user' => jsonResponse({'name': 'Test User'}),
      '/api/users/search' =>
        search?.call(request) ??
            jsonResponse({
              'users': [_seojun, _doyun],
            }),
      _ => create?.call() ?? jsonResponse({...teamJson, 'id': 7}, 201),
    };

// '열기'를 누르면 그룹 만들기를 열고, 닫히면서 받은 값을 글자로 보여 준다
class _Start extends StatefulWidget {
  const new();

  @override
  State<_Start> createState() => _StartState();
}

class _StartState extends State<_Start> {
  Object? _result = '아직';

  @override
  Widget build(BuildContext context) => Scaffold(
    body: TextButton(
      onPressed: () async {
        final result = await context.push<int>('/new');
        setState(() => _result = result);
      },
      child: Text('열기 $_result'),
    ),
  );
}

// 그룹 만들기 1단계에서 시작한다. 보낸 요청은 sent에 쌓인다
Future<void> _pumpCreate(
  WidgetTester tester,
  List<http.Request> sent,
  Future<http.Response> Function(http.Request) respond,
) async {
  usePhoneSize(tester);
  final apiClient = mockApiClient((request) {
    sent.add(request);
    return respond(request);
  });
  final viewModel = GroupCreateViewModel(
    groupRepository: GroupRepository(apiClient: apiClient),
    authRepository: AuthRepository(apiClient: apiClient),
  )..loadMyName();
  addTearDown(viewModel.dispose);

  await tester.pumpWidget(
    MaterialApp.router(
      theme: appTheme,
      routerConfig: GoRouter(
        routes: [
          GoRoute(
            path: '/',
            builder: (context, state) => _Start(),
            routes: [
              GoRoute(
                path: 'new',
                builder: (context, state) =>
                    GroupCreateScreen(viewModel: viewModel),
              ),
            ],
          ),
        ],
      ),
    ),
  );
  await _tap(tester, find.textContaining('열기'));
}

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Future<void> _type(WidgetTester tester, String hint, String text) async {
  await tester.enterText(find.widgetWithText(TextField, hint), text);
  await tester.pumpAndSettle();
}

// 하단 버튼을 누를 수 있는지
bool _enabled(WidgetTester tester) =>
    tester.widget<PrimaryButton>(find.byType(PrimaryButton)).onPressed != null;

// 이름과 관계를 넣고 3단계(그룹원 초대)까지 간다
Future<void> _goToInvite(WidgetTester tester) async {
  await _type(tester, '그룹 이름', '우리 팀');
  await _tap(tester, find.text('다음'));
  await _tap(tester, find.text('회사/팀'));
  await _tap(tester, find.text('다음'));
}

// 번호 전체로 찾는다
Future<void> _search(WidgetTester tester) async {
  await _type(tester, '전화번호 전체 또는 뒤 4자리', '010-1111-2222');
  await _tap(tester, find.text('회원 찾기'));
}

final _createButton = find.widgetWithText(PrimaryButton, '그룹 만들기');

const _agree = '그룹 내용과 유의사항을 확인했어요 (필수)';

void main() {
  testWidgets('이름이 비면 다음으로 갈 수 없다', (tester) async {
    await _pumpCreate(tester, [], _server());

    expect(find.text('1/3 그룹 이름'), findsOneWidget);
    expect(_enabled(tester), isFalse);

    // 공백만 있어도 빈 이름이다
    await _type(tester, '그룹 이름', '   ');
    expect(_enabled(tester), isFalse);

    await _type(tester, '그룹 이름', '우리 팀');
    expect(_enabled(tester), isTrue);
    // 미리보기에 이름과 내 이름이 보인다
    expect(find.text('우리 팀'), findsNWidgets(2));
    expect(find.text('Test User · 그룹장'), findsOneWidget);
  });

  testWidgets('색을 고르면 미리보기의 아이콘 칸 색이 바뀐다', (tester) async {
    await _pumpCreate(tester, [], _server());
    Color iconColor() =>
        tester.widget<GroupIcon>(find.byType(GroupIcon)).color.color;

    expect(iconColor(), AppColors.groupLavender);
    expect(
      tester.getSemantics(find.bySemanticsLabel('라벤더')),
      isSemantics(label: '라벤더', isButton: true, isSelected: true),
    );

    await _tap(tester, find.bySemanticsLabel('민트'));
    expect(iconColor(), AppColors.groupMint);
  });

  testWidgets('관계를 고르지 않으면 다음으로 갈 수 없고, 직접 입력은 이름을 써야 갈 수 있다', (tester) async {
    await _pumpCreate(tester, [], _server());
    await _type(tester, '그룹 이름', '우리 팀');
    await _tap(tester, find.text('다음'));

    expect(find.text('2/3 그룹 관계'), findsOneWidget);
    expect(_enabled(tester), isFalse);
    // 직접 입력을 고르기 전에는 관계 이름을 쓸 수 없다
    expect(
      tester
          .widget<TextField>(find.widgetWithText(TextField, '최대 10자'))
          .enabled,
      isFalse,
    );

    await _tap(tester, find.text('가족'));
    expect(_enabled(tester), isTrue);

    await _tap(tester, find.text('직접 입력').first);
    expect(_enabled(tester), isFalse);

    await _type(tester, '최대 10자', '조기축구');
    expect(_enabled(tester), isTrue);
  });

  testWidgets('번호가 10~11자리이거나, 4자리에 이름이 있어야 회원을 찾을 수 있다', (tester) async {
    final sent = <http.Request>[];
    await _pumpCreate(tester, sent, _server());
    await _goToInvite(tester);
    bool canSearch() =>
        tester
            .widget<FilledButton>(find.widgetWithText(FilledButton, '회원 찾기'))
            .onPressed !=
        null;

    expect(find.text('3/3 그룹원 초대'), findsOneWidget);
    expect(canSearch(), isFalse);

    await _type(tester, '전화번호 전체 또는 뒤 4자리', '2222');
    expect(canSearch(), isFalse);

    await _type(tester, '뒤 4자리로 찾을 때 입력해 주세요', '박서준');
    expect(canSearch(), isTrue);

    await _type(tester, '전화번호 전체 또는 뒤 4자리', '01011112');
    expect(canSearch(), isFalse);

    // -와 빈칸은 세지 않고, 서버에도 빼고 보낸다
    await _type(tester, '전화번호 전체 또는 뒤 4자리', '010-1111 2222');
    expect(canSearch(), isTrue);

    await _tap(tester, find.text('회원 찾기'));
    expect(jsonDecode(sent.last.body), {'phone': '01011112222', 'name': '박서준'});
    expect(find.text('찾은 회원 2명'), findsOneWidget);
    expect(find.text('010-****-2222'), findsOneWidget);
  });

  testWidgets('찾은 회원을 고르면 칩이 생기고 버튼이 "N명 초대하고 그룹 만들기"가 된다', (tester) async {
    await _pumpCreate(tester, [], _server());
    await _goToInvite(tester);
    expect(find.text('그룹 만들기'), findsNWidgets(2)); // 제목과 버튼

    await _search(tester);
    await _tap(tester, find.text('박*준'));

    expect(find.bySemanticsLabel('박*준 선택 빼기'), findsOneWidget);
    expect(find.text('1명 초대하고 그룹 만들기'), findsOneWidget);
  });

  testWidgets('다시 찾아도 고른 회원은 칩에 남는다', (tester) async {
    var users = [_seojun];
    await _pumpCreate(
      tester,
      [],
      _server(search: (_) => jsonResponse({'users': users})),
    );
    await _goToInvite(tester);
    await _search(tester);
    await _tap(tester, find.text('박*준'));

    users = [_doyun];
    await _search(tester);
    await _tap(tester, find.text('이*윤'));

    expect(find.bySemanticsLabel('박*준 선택 빼기'), findsOneWidget);
    expect(find.text('2명 초대하고 그룹 만들기'), findsOneWidget);
  });

  testWidgets('칩을 누르면 고른 회원에서 빠진다', (tester) async {
    await _pumpCreate(tester, [], _server());
    await _goToInvite(tester);
    await _search(tester);
    await _tap(tester, find.text('박*준'));

    await _tap(tester, find.bySemanticsLabel('박*준 선택 빼기'));

    expect(find.bySemanticsLabel('박*준 선택 빼기'), findsNothing);
    expect(find.textContaining('초대하고'), findsNothing);
    // 찾은 회원 줄의 체크도 풀린다
    expect(
      tester
          .widgetList<CheckboxListTile>(find.byType(CheckboxListTile))
          .first
          .value,
      isFalse,
    );
  });

  testWidgets('찾은 회원이 없으면 안내 문구를 보여 준다', (tester) async {
    await _pumpCreate(
      tester,
      [],
      _server(search: (_) => jsonResponse({'users': <Object>[]})),
    );
    await _goToInvite(tester);
    await _search(tester);

    expect(find.text('찾는 회원이 없어요. 번호와 이름을 다시 확인해 주세요'), findsOneWidget);
    expect(find.textContaining('찾은 회원'), findsNothing);
  });

  testWidgets('회원 찾기가 실패하면 문구를 보여 주고 앞서 찾은 회원을 지운다', (tester) async {
    var status = 200;
    await _pumpCreate(
      tester,
      [],
      _server(
        search: (_) => status == 200
            ? jsonResponse({
                'users': [_seojun],
              })
            : http.Response('', status),
      ),
    );
    await _goToInvite(tester);
    await _search(tester);
    expect(find.text('찾은 회원 1명'), findsOneWidget);

    status = 429;
    await _search(tester);
    expect(find.text('잠시 뒤에 다시 찾아 주세요'), findsOneWidget);
    expect(find.textContaining('찾은 회원'), findsNothing);

    status = 500;
    await _search(tester);
    expect(find.text('회원을 찾지 못했어요. 다시 해 주세요'), findsOneWidget);
  });

  testWidgets('동의해야 만들 수 있다', (tester) async {
    await _pumpCreate(tester, [], _server());
    await _goToInvite(tester);

    expect(_enabled(tester), isFalse);

    await _tap(tester, find.text(_agree));
    expect(_enabled(tester), isTrue);
  });

  testWidgets('만들면 고른 값을 보내고 완료 화면을 보여 준다', (tester) async {
    final sent = <http.Request>[];
    await _pumpCreate(tester, sent, _server());
    await _type(tester, '그룹 이름', ' 우리 팀 ');
    await _tap(tester, find.bySemanticsLabel('민트'));
    await _tap(tester, find.text('다음'));
    await _tap(tester, find.text('회사/팀'));
    await _tap(tester, find.text('다음'));
    await _search(tester);
    await _tap(tester, find.text('박*준'));
    await _tap(tester, find.text(_agree));

    await _tap(tester, find.text('1명 초대하고 그룹 만들기'));

    expect(sent.last.url.path, '/api/groups');
    expect(jsonDecode(sent.last.body), {
      'name': '우리 팀',
      'color': 'mint',
      'relation': 'team',
      'invitee_ids': [11],
    });
    expect(find.text('우리 팀'), findsOneWidget);
    expect(find.text('그룹을 만들었어요'), findsOneWidget);
    expect(find.text('Test User'), findsOneWidget);
    expect(find.text('나 · 그룹장'), findsOneWidget);
    expect(find.text('박*준'), findsOneWidget);
    expect(find.text('초대 보냄'), findsOneWidget);
    expect(find.text('회사/팀'), findsOneWidget);

    // 완료에서 뒤로 가면 단계로 돌아가지 않고 닫힌다
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('열기 null'), findsOneWidget);
  });

  testWidgets('보내는 동안 고른 회원을 빼도 완료 화면은 초대한 회원을 보여 준다', (tester) async {
    final created = Completer<http.Response>();
    final server = _server();
    await _pumpCreate(
      tester,
      [],
      (request) =>
          request.url.path == '/api/groups' ? created.future : server(request),
    );
    await _goToInvite(tester);
    await _search(tester);
    await _tap(tester, find.text('박*준'));
    await _tap(tester, find.text(_agree));

    // 응답이 오기 전에 고른 회원을 뺀다
    await tester.tap(find.text('1명 초대하고 그룹 만들기'));
    await tester.pump();
    await tester.tap(find.bySemanticsLabel('박*준 선택 빼기'));
    await tester.pump();
    created.complete(jsonResponse({...teamJson, 'id': 7}, 201));
    await tester.pumpAndSettle();

    expect(find.text('그룹을 만들었어요'), findsOneWidget);
    expect(find.text('박*준'), findsOneWidget);
    expect(find.text('초대 보냄'), findsOneWidget);
  });

  testWidgets('직접 입력한 관계는 관계 이름도 보낸다', (tester) async {
    final sent = <http.Request>[];
    await _pumpCreate(tester, sent, _server());
    await _type(tester, '그룹 이름', '우리 팀');
    await _tap(tester, find.text('다음'));
    await _tap(tester, find.text('직접 입력').first);
    await _type(tester, '최대 10자', '조기축구');
    await _tap(tester, find.text('다음'));
    await _tap(tester, find.text(_agree));

    await _tap(tester, _createButton);

    expect(jsonDecode(sent.last.body), {
      'name': '우리 팀',
      'color': 'lavender',
      'relation': 'custom',
      'relation_label': '조기축구',
      'invitee_ids': <Object>[],
    });
  });

  testWidgets('만들기가 실패하면 문구를 보여 주고 3단계에 머문다', (tester) async {
    await _pumpCreate(
      tester,
      [],
      _server(create: () => http.Response('', 500)),
    );
    await _goToInvite(tester);
    await _tap(tester, find.text(_agree));

    await _tap(tester, _createButton);

    expect(find.text('그룹을 만들지 못했어요. 다시 해 주세요'), findsOneWidget);
    expect(find.text('3/3 그룹원 초대'), findsOneWidget);
    expect(_enabled(tester), isTrue);
  });

  testWidgets('2·3단계에서 뒤로 가면 앞 단계로 가고 입력한 값이 남아 있다', (tester) async {
    await _pumpCreate(tester, [], _server());
    await _goToInvite(tester);
    await _type(tester, '전화번호 전체 또는 뒤 4자리', '2222');

    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('2/3 그룹 관계'), findsOneWidget);

    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('1/3 그룹 이름'), findsOneWidget);
    expect(find.widgetWithText(TextField, '우리 팀'), findsOneWidget);

    // 다시 앞으로 가도 남아 있다
    await _tap(tester, find.text('다음'));
    expect(_enabled(tester), isTrue);
    await _tap(tester, find.text('다음'));
    expect(find.widgetWithText(TextField, '2222'), findsOneWidget);

    // 1단계에서 뒤로 가면 닫힌다
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('열기 null'), findsOneWidget);
  });

  testWidgets('그룹으로 가기를 누르면 만든 그룹의 번호를 돌려주며 닫힌다', (tester) async {
    await _pumpCreate(tester, [], _server());
    await _goToInvite(tester);
    await _tap(tester, find.text(_agree));
    await _tap(tester, _createButton);

    await _tap(tester, find.text('그룹으로 가기'));

    expect(find.text('열기 7'), findsOneWidget);
  });

  testWidgets('글자를 3.1배로 키워도 그룹 만들기는 넘치지 않는다', (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 3.1;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await _pumpCreate(tester, [], _server());
    await _goToInvite(tester);
    await _search(tester);
    await _tap(tester, find.text('박*준'));
    await _tap(tester, find.text('이*윤'));
    await _tap(tester, find.text(_agree));
    await _tap(tester, find.textContaining('초대하고'));

    expect(find.text('그룹을 만들었어요'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
