import 'dart:convert';

import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:prepay_app/data/repositories/point_repository.dart';
import 'package:prepay_app/data/services/api_client.dart';
import 'package:prepay_app/domain/models/store.dart';
import 'package:prepay_app/ui/core/format.dart';
import 'package:prepay_app/ui/core/theme.dart';
import 'package:prepay_app/ui/core/widgets/app_tab_bar.dart';
import 'package:prepay_app/ui/wallet_pay/view_models/wallet_view_model.dart';
import 'package:prepay_app/ui/wallet_pay/widgets/balance_card.dart';
import 'package:prepay_app/ui/wallet_pay/widgets/store_card.dart';
import 'package:prepay_app/ui/wallet_pay/widgets/store_tabs.dart';
import 'package:prepay_app/ui/wallet_pay/widgets/wallet_header.dart';

// 서버 WalletController 와 같은 모양의 응답
const _walletJson = {
  'charge': 320000,
  'shared': 150000,
  'service': 30000,
  'saved_won': 32500,
  'stores': [
    {
      'id': 1,
      'name': '행복식당 1',
      'kind': 'food',
      'visit_count': 12,
      'saved_won': 8400,
      'items': [
        {'type': 'charge', 'amount': 150000, 'days_left': null},
        {'type': 'shared', 'amount': 100000, 'days_left': 100},
        {'type': 'service', 'amount': 30000, 'days_left': 365},
      ],
    },
    {
      'id': 2,
      'name': '하루카페2',
      'kind': 'cafe',
      'visit_count': 3,
      'saved_won': 2500,
      'items': [
        {'type': 'charge', 'amount': 100000, 'days_left': null},
      ],
    },
  ],
};

WalletViewModel _viewModelReturning(http.Response response) => WalletViewModel(
  pointRepository: PointRepository(
    apiClient: ApiClient(
      baseUrl: 'http://test',
      client: MockClient((_) async => response),
    ),
  ),
);

void main() {
  test('숫자에 쉼표를 넣는다', () {
    expect(formatNumber(500000), '500,000');
    expect(formatNumber(999), '999');
  });

  test('일시는 기기 시간대와 상관없이 한국 시간으로 보여 준다', () {
    // 서버는 +09:00으로 주지만 DateTime.parse는 UTC로 바꿔 둔다
    expect(
      formatDateTime(DateTime.parse('2026-10-27T12:00:00+09:00')),
      '2026.10.27 12:00',
    );
    expect(
      formatDateTime(DateTime.utc(2026, 10, 27, 20, 30)),
      '2026.10.28 05:30',
    );
  });

  test('지갑을 불러오고 포인트 상세를 접고 편다', () async {
    // 한글이 들어 있어서 utf8바이트로 응답을 만든다.
    final viewModel = _viewModelReturning(
      http.Response.bytes(utf8.encode(jsonEncode(_walletJson)), 200),
    );
    expect(viewModel.loading, isTrue);

    await viewModel.load();
    final wallet = viewModel.wallet!;
    expect(wallet.total, 500000);
    expect(wallet.stores.first.id, 1);
    expect(wallet.stores.first.kind, StoreKind.food);

    final first = wallet.stores.first.id;
    expect(viewModel.expandedStoreId, first);
    viewModel.toggleDetail(first);
    expect(viewModel.expandedStoreId, isNull);
  });

  test('서버가 실패하면 실패 상태가 된다', () async {
    final viewModel = _viewModelReturning(http.Response('', 500));

    await viewModel.load();
    expect(viewModel.failed, isTrue);
    expect(viewModel.loading, isFalse);
    expect(viewModel.wallet, isNull);
  });

  testWidgets('글자를 3.1배로 키워도 내 가게 화면은 넘치거나 잘리지 않는다', (tester) async {
    tester.view.physicalSize = Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    tester.platformDispatcher.textScaleFactorTestValue = 3.1;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final viewModel = _viewModelReturning(
      http.Response.bytes(utf8.encode(jsonEncode(_walletJson)), 200),
    );
    await viewModel.load();
    final wallet = viewModel.wallet!;

    // 화면의 ListView는 보이는 줄만 그려서 부품을 Column에 모두 놓는다
    await tester.pumpWidget(
      MaterialApp(
        theme: appTheme,
        home: Scaffold(
          bottomNavigationBar: AppTabBar(current: AppTab.wallet),
          body: SingleChildScrollView(
            child: Column(
              children: [
                WalletHeader(groups: false),
                BalanceCard(wallet),
                StoreTabs(count: wallet.stores.length),
                StoreCard(
                  wallet.stores.first,
                  expanded: true,
                  onToggleDetail: () {},
                  onUse: () {},
                ),
              ],
            ),
          ),
        ),
      ),
    );

    // 글자가 폭을 넘으면 RenderFlex overflow가 난다
    expect(tester.takeException(), isNull);
    // 높이를 고정한 칸에서는 글자 아래가 잘린다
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
  });
}
