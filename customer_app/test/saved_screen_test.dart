import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';
import 'package:prepay_app/data/repositories/saved_repository.dart';
import 'package:prepay_app/ui/core/theme.dart';
import 'package:prepay_app/ui/saved/widgets/saved_screen.dart';
import 'package:prepay_app/ui/shop/widgets/store_row.dart';

import 'saved_fixtures.dart';

void main() {
  setUp(() => FlutterSecureStorage.setMockInitialValues({}));

  testWidgets('저장한 가게를 최근 저장한 순으로 보여 주고 칩으로 거른다', (tester) async {
    await _pumpSaved(tester, buildSavedRepository([], savedServer(_saved)));
    expect(find.text('저장한 가게'), findsOneWidget);
    expect(tester.getSemantics(find.text('전체 3')), _selected(true));
    expect(tester.getSemantics(find.text('기본 리스트 2')), _selected(false));
    expect(tester.getSemantics(find.text('강남 맛집 1')), _selected(false));
    expect(find.text('가게 3곳'), findsOneWidget);
    expect(_rowNames(tester), ['정육식당', '하루카페 강남점', '봄꽃집']);

    await tester.tap(find.text('강남 맛집 1'));
    await tester.pump();
    expect(tester.getSemantics(find.text('강남 맛집 1')), _selected(true));
    expect(tester.getSemantics(find.text('전체 3')), _selected(false));
    expect(find.text('가게 1곳'), findsOneWidget);
    expect(_rowNames(tester), ['하루카페 강남점']);
  });

  testWidgets('저장을 풀면 줄이 사라지고 되돌리기로 돌아온다', (tester) async {
    final sent = <http.Request>[];
    await _pumpSaved(tester, buildSavedRepository(sent, savedServer(_saved)));

    await tester.tap(_cafeBookmark);
    await tester.pumpAndSettle();
    expect(_rowNames(tester), ['정육식당', '봄꽃집']);
    expect(find.text('가게 2곳'), findsOneWidget);
    expect(find.text('강남 맛집 0'), findsOneWidget);

    // 되돌리기는 새로 저장하는 것이라 맨 위로 온다
    await tester.tap(find.text('되돌리기'));
    await tester.pumpAndSettle();
    expect(_rowNames(tester), ['하루카페 강남점', '정육식당', '봄꽃집']);
    expect(find.text('강남 맛집 1'), findsOneWidget);
    expect(jsonDecode(sent.last.body), {
      'list_ids': [7],
    });
  });

  testWidgets('저장한 가게가 없으면 가게 찾기 버튼이 있는 빈 화면이다', (tester) async {
    await _pumpSaved(
      tester,
      buildSavedRepository([], savedServer(savedJson([defaultList]))),
    );
    expect(find.text('전체 0'), findsOneWidget);
    expect(find.text('기본 리스트 0'), findsOneWidget);
    expect(find.text('아직 저장한 가게가 없어요'), findsOneWidget);
    expect(find.text('가게찾기에서 저장 버튼을 눌러 보세요'), findsOneWidget);

    await tester.tap(find.text('가게 찾기'));
    await tester.pumpAndSettle();
    expect(find.text('가게찾기 화면'), findsOneWidget);
  });

  testWidgets('고른 리스트가 비면 그 리스트의 빈 화면이다', (tester) async {
    await _pumpSaved(tester, buildSavedRepository([], savedServer(_saved)));
    await tester.tap(find.text('강남 맛집 1'));
    await tester.pump();

    await tester.tap(_cafeBookmark);
    await tester.pumpAndSettle();
    expect(tester.getSemantics(find.text('강남 맛집 0')), _selected(true));
    expect(find.text('이 리스트에 담은 가게가 없어요'), findsOneWidget);
    expect(find.text('가게 찾기'), findsNothing);
  });

  testWidgets('불러오지 못하면 다시 시도할 수 있다', (tester) async {
    var fail = true;
    final server = savedServer(_saved);
    await _pumpSaved(
      tester,
      buildSavedRepository(
        [],
        (request) async => fail ? jsonResponse({}, 500) : server(request),
      ),
    );
    expect(find.text('저장한 가게를 불러오지 못했어요'), findsOneWidget);

    fail = false;
    await tester.tap(find.text('다시 불러오기'));
    await tester.pumpAndSettle();
    expect(find.text('가게 3곳'), findsOneWidget);
  });

  testWidgets('설정 버튼은 저장 리스트 관리를, 가게 줄은 가게 상세를 연다', (tester) async {
    final router = await _pumpSaved(
      tester,
      buildSavedRepository([], savedServer(_saved)),
    );

    await tester.tap(find.byTooltip('저장 리스트 관리'));
    await tester.pumpAndSettle();
    expect(find.text('저장 리스트 관리 화면'), findsOneWidget);

    router.pop();
    await tester.pumpAndSettle();
    await tester.tap(find.text('봄꽃집'));
    await tester.pumpAndSettle();
    expect(find.text('가게 5 상세'), findsOneWidget);
  });
}

// 리스트 둘에 가게 셋. 하루카페 강남점만 강남 맛집에 있다
final _saved = savedJson(
  [
    {...defaultList, 'store_count': 2},
    {...gangnamList, 'store_count': 1},
  ],
  [
    {
      ...cafeJson,
      'list_ids': [7],
    },
    flowerJson,
    {
      'id': 8,
      'name': '정육식당',
      'kind': 'food',
      'max_discount_rate': 10,
      'list_ids': [1],
      'saved_at': '2026-12-01T08:00:00+09:00',
    },
  ],
);

final _cafeBookmark = find.bySemanticsLabel('하루카페 강남점 저장');

// 리스트 칩의 고름 상태
Matcher _selected(bool selected) =>
    isSemantics(hasSelectedState: true, isSelected: selected);

// 화면에 보이는 가게 줄의 가게 이름. 위에서부터
List<String> _rowNames(WidgetTester tester) => [
  for (final row in tester.widgetList<StoreRow>(find.byType(StoreRow)))
    row.store.name,
];

// 시안과 같은 390x844 화면에 띄운다. 오가는 화면은 이름만 보이는 화면으로 둔다
Future<GoRouter> _pumpSaved(
  WidgetTester tester,
  SavedRepository savedRepository,
) async {
  tester.view.physicalSize = Size(390, 844);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  final router = GoRouter(
    initialLocation: '/saved',
    routes: [
      GoRoute(
        path: '/saved',
        builder: (context, state) =>
            SavedScreen(savedRepository: savedRepository),
        routes: [
          GoRoute(
            path: 'lists',
            builder: (context, state) => Text('저장 리스트 관리 화면'),
          ),
        ],
      ),
      GoRoute(
        path: '/shop',
        builder: (context, state) => Text('가게찾기 화면'),
        routes: [
          GoRoute(
            path: ':id',
            builder: (context, state) =>
                Text('가게 ${state.pathParameters['id']} 상세'),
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
