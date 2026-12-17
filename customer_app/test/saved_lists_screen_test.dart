import 'package:flutter/rendering.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';
import 'package:prepay_app/data/repositories/saved_repository.dart';
import 'package:prepay_app/ui/core/theme.dart';
import 'package:prepay_app/ui/saved/widgets/saved_lists_screen.dart';
import 'package:prepay_app/ui/saved/widgets/saved_screen.dart';

import 'saved_fixtures.dart';

void main() {
  setUp(() => FlutterSecureStorage.setMockInitialValues({}));

  testWidgets('리스트마다 가게 수와 버튼을 보여 주고, 기본 리스트는 지울 수 없다', (tester) async {
    await _pumpLists(tester, buildSavedRepository([], savedServer(_saved)));
    expect(find.text('저장 리스트 관리'), findsOneWidget);
    expect(find.text('기본'), findsOneWidget);
    expect(find.text('가게 2곳'), findsOneWidget);
    expect(find.text('가게 1곳'), findsOneWidget);
    expect(find.text('가게 없음'), findsOneWidget);
    expect(find.byTooltip('기본 리스트 이름 바꾸기'), findsOneWidget);
    expect(find.byTooltip('기본 리스트 지우기'), findsNothing);
    expect(find.byTooltip('강남 맛집 이름 바꾸기'), findsOneWidget);
    expect(find.byTooltip('강남 맛집 지우기'), findsOneWidget);
  });

  testWidgets('이름을 바꾸고 새 리스트를 만든다', (tester) async {
    final sent = <http.Request>[];
    await _pumpLists(tester, buildSavedRepository(sent, savedServer(_saved)));

    await tester.tap(find.byTooltip('강남 맛집 이름 바꾸기'));
    await tester.pumpAndSettle();
    expect(find.text('리스트 이름 바꾸기'), findsOneWidget);
    expect(find.widgetWithText(TextField, '강남 맛집'), findsOneWidget);
    await tester.enterText(find.byType(TextField), '강남 카페');
    await tester.pump();
    await tester.tap(find.text('바꾸기'));
    await tester.pumpAndSettle();
    expect(find.text('강남 카페'), findsOneWidget);
    expect(find.text('가게 1곳'), findsOneWidget);

    await tester.tap(find.text('새 리스트 만들기'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), '데이트');
    await tester.pump();
    await tester.tap(find.text('만들기'));
    await tester.pumpAndSettle();
    expect(find.text('데이트'), findsOneWidget);
    expect(_requests(sent), [
      'PUT /api/saved-lists/7 {"name":"강남 카페"}',
      'POST /api/saved-lists {"name":"데이트"}',
    ]);
  });

  testWidgets('지우기를 확인하면 지우고, 그 리스트에만 있던 가게는 기본 리스트에 있다', (tester) async {
    final sent = <http.Request>[];
    await _pumpLists(tester, buildSavedRepository(sent, savedServer(_saved)));

    await tester.tap(find.byTooltip('강남 맛집 지우기'));
    await tester.pumpAndSettle();
    expect(find.text("'강남 맛집' 리스트를\n지울까요?"), findsOneWidget);
    expect(find.text('이 리스트에만 담긴 가게는 기본 리스트에 남아요.'), findsOneWidget);
    await tester.tap(find.text('지우기'));
    await tester.pumpAndSettle();
    expect(find.text('강남 맛집'), findsNothing);
    expect(find.text('가게 3곳'), findsOneWidget);
    expect(_requests(sent), ['DELETE /api/saved-lists/7 ']);
  });

  testWidgets('지우지 못하면 창을 닫고 다시 해 달라고 알린다', (tester) async {
    final server = savedServer(_saved);
    await _pumpLists(
      tester,
      buildSavedRepository(
        [],
        (request) async => request.method == 'DELETE'
            ? jsonResponse({}, 500)
            : server(request),
      ),
    );

    await tester.tap(find.byTooltip('강남 맛집 지우기'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('지우기'));
    await tester.pumpAndSettle();
    expect(find.byType(Dialog), findsNothing);
    expect(find.text('지우지 못했어요. 다시 해 주세요.'), findsOneWidget);
    expect(find.text('강남 맛집'), findsOneWidget);
  });

  testWidgets('버튼이 막히기 전에 두 번 눌러도 한 번만 보내고 창만 닫는다', (tester) async {
    final sent = <http.Request>[];
    await _pumpLists(tester, buildSavedRepository(sent, savedServer(_saved)));

    await tester.tap(find.byTooltip('강남 맛집 지우기'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('지우기'));
    await tester.tap(find.text('지우기'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('새 리스트 만들기'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), '데이트');
    await tester.pump();
    await tester.tap(find.text('만들기'));
    await tester.tap(find.text('만들기'));
    await tester.pumpAndSettle();

    expect(_requests(sent), [
      'DELETE /api/saved-lists/7 ',
      'POST /api/saved-lists {"name":"데이트"}',
    ]);
    expect(find.text('저장 리스트 관리'), findsOneWidget);
  });

  testWidgets('저장한 가게에서 고른 리스트를 지우고 돌아오면 전체가 보인다', (tester) async {
    final router = await _pumpLists(
      tester,
      buildSavedRepository([], savedServer(_saved)),
      location: '/saved',
    );
    await tester.tap(find.text('강남 맛집 1'));
    await tester.pump();
    await tester.tap(find.byTooltip('저장 리스트 관리'));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('강남 맛집 지우기'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('지우기'));
    await tester.pumpAndSettle();
    router.pop();
    await tester.pumpAndSettle();
    expect(
      tester.getSemantics(find.text('전체 3')),
      isSemantics(hasSelectedState: true, isSelected: true),
    );

    await tester.tap(find.text('기본 리스트 3'));
    await tester.pump();
    expect(find.text('봄꽃집'), findsOneWidget);
  });

  testWidgets('리스트가 20개면 새로 만들 수 없고 이유를 보여 준다', (tester) async {
    await _pumpLists(
      tester,
      buildSavedRepository(
        [],
        savedServer(
          savedJson([
            defaultList,
            for (var id = 2; id <= 20; id++)
              {
                'id': id,
                'name': '리스트 $id',
                'is_default': false,
                'store_count': 0,
              },
          ]),
        ),
      ),
    );
    await tester.scrollUntilVisible(find.text('리스트는 20개까지 만들 수 있어요'), 300);

    await tester.tap(find.text('새 리스트 만들기'));
    await tester.pumpAndSettle();
    expect(find.byType(Dialog), findsNothing);
  });

  testWidgets('글자를 3.1배로 키워도 저장한 가게, 리스트 관리, 시트가 넘치거나 잘리지 않는다', (tester) async {
    // 화면을 길게 해서 목록을 모두 그린다
    tester.view.physicalSize = Size(390, 4000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    tester.platformDispatcher.textScaleFactorTestValue = 3.1;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await _pumpLists(
      tester,
      buildSavedRepository([], savedServer(_saved)),
      location: '/saved',
      phoneSize: false,
    );
    _expectTextFits(tester);

    await tester.longPress(cafeBookmark);
    await tester.pumpAndSettle();
    expect(find.text('담을 리스트'), findsOneWidget);
    _expectTextFits(tester);

    Navigator.pop(tester.element(find.text('담을 리스트')));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('저장 리스트 관리'));
    await tester.pumpAndSettle();
    _expectTextFits(tester);

    await tester.tap(find.byTooltip('강남 맛집 지우기'));
    await tester.pumpAndSettle();
    _expectTextFits(tester);
  });

  testWidgets('폰 화면에서 글자를 3.1배로 키우고 키보드가 올라와도 창이 넘치지 않는다', (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 3.1;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    const name = '강남역근처주말브런치맛집모음집'; // 15자
    await _pumpLists(
      tester,
      buildSavedRepository(
        [],
        savedServer(
          savedJson([
            defaultList,
            {...gangnamList, 'name': name},
          ]),
        ),
      ),
    );
    await tester.scrollUntilVisible(find.byTooltip('$name 지우기'), 200);

    await tester.tap(find.byTooltip('$name 지우기'));
    await tester.pumpAndSettle();
    _expectTextFits(tester);
    await tester.tap(find.text('취소'));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('$name 이름 바꾸기'));
    await tester.pumpAndSettle();
    tester.view.viewInsets = FakeViewPadding(bottom: 336);
    await tester.pumpAndSettle();
    _expectTextFits(tester);
  });
}

// 리스트 셋에 가게 셋. 봄꽃집만 강남 맛집에 있다
final _saved = savedJson(
  [
    {...defaultList, 'store_count': 2},
    {...gangnamList, 'store_count': 1},
    {'id': 9, 'name': '주말 브런치', 'is_default': false, 'store_count': 0},
  ],
  [
    {
      ...cafeJson,
      'list_ids': [1],
    },
    {
      ...flowerJson,
      'list_ids': [7],
    },
    {
      'id': 8,
      'name': '정육식당',
      'kind': 'food',
      'category': '한식',
      'category_id': 6,
      'max_discount_rate': 10,
      'list_ids': [1],
      'saved_at': '2026-12-01T08:00:00+09:00',
    },
  ],
);

// 첫 받기 뒤에 보낸 요청. 위에서부터
List<String> _requests(List<http.Request> sent) => [
  for (final request in sent.skip(1))
    '${request.method} ${request.url.path} ${request.body}',
];

// 넘치면 예외가 나고, 높이를 고정한 칸에서는 글자 아래가 잘린다
void _expectTextFits(WidgetTester tester) {
  expect(tester.takeException(), isNull);
  for (final paragraph in tester.renderObjectList<RenderParagraph>(
    find.byType(RichText),
  )) {
    expect(
      paragraph.size.height,
      greaterThanOrEqualTo(
        paragraph.getMinIntrinsicHeight(paragraph.size.width),
      ),
      reason: '${paragraph.text.toPlainText()}의 아래가 잘렸다',
    );
  }
}

// 저장 리스트 관리를 띄운다. 저장한 가게가 그 아래에 있어서 뒤로 가면 저장한 가게다
Future<GoRouter> _pumpLists(
  WidgetTester tester,
  SavedRepository savedRepository, {
  String location = '/saved/lists',
  bool phoneSize = true,
}) async {
  if (phoneSize) usePhoneSize(tester);

  final router = GoRouter(
    initialLocation: location,
    routes: [
      GoRoute(
        path: '/saved',
        builder: (context, state) =>
            SavedScreen(savedRepository: savedRepository),
        routes: [
          GoRoute(
            path: 'lists',
            builder: (context, state) =>
                SavedListsScreen(savedRepository: savedRepository),
          ),
        ],
      ),
    ],
  );
  addTearDown(router.dispose);

  await tester.pumpWidget(
    MaterialApp.router(theme: appTheme, routerConfig: router),
  );
  await tester.pumpAndSettle();
  return router;
}
