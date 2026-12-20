import 'package:material_ui/material_ui.dart';

import '../../../data/repositories/saved_repository.dart';
import '../../core/tokens.dart';
import '../../core/widgets/app_tab_bar.dart';
import '../../core/widgets/load_error.dart';
import '../../core/widgets/tab_header.dart';
import '../../shop/widgets/store_list.dart';
import '../view_models/home_view_model.dart';
import 'category_shortcuts.dart';
import 'point_summary_card.dart';

// 홈. 지금 있는 데이터로 되는 섹션만 보여 준다
class HomeScreen extends StatelessWidget {
  const new({
    super.key,
    required this.viewModel,
    required this.savedRepository,
  });

  final HomeViewModel viewModel;
  final SavedRepository savedRepository;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      bottomNavigationBar: AppTabBar(current: AppTab.home),
      body: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TabHeader('즐겨찾는 가게'),
            Expanded(
              child: ListenableBuilder(
                listenable: viewModel,
                builder: (context, _) {
                  final data = viewModel.data;
                  if (data == null) {
                    return viewModel.failed
                        ? LoadError('홈을 불러오지 못했어요', onRetry: viewModel.load)
                        : Center(child: CircularProgressIndicator());
                  }
                  return ListView(
                    padding: EdgeInsets.only(top: 8, bottom: 24),
                    children: [
                      PointSummaryCard(name: data.name, wallet: data.wallet),
                      CategoryShortcuts(),
                      if (data.topDiscount.isNotEmpty)
                        _Section(
                          '할인율 높은 가성비 가게',
                          subtitle: '충전할 때 가장 많이 아낄 수 있어요',
                          child: StoreList(
                            data.topDiscount,
                            savedRepository: savedRepository,
                            ranked: true,
                          ),
                        ),
                      if (data.newest.isNotEmpty)
                        _Section(
                          '새로 들어온 가게',
                          child: StoreList(
                            data.newest,
                            savedRepository: savedRepository,
                          ),
                        ),
                      _Footer(),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// 홈의 섹션. 제목과 설명 아래에 내용
class _Section extends StatelessWidget {
  const new(this.title, {this.subtitle, required this.child});

  final String title;
  final String? subtitle;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(top: 32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 10,
        children: [
          Padding(
            padding: EdgeInsets.symmetric(horizontal: AppSpace.gutter),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 2,
              children: [
                Semantics(
                  header: true,
                  child: Text(title, style: AppText.section),
                ),
                if (subtitle case final subtitle?)
                  Text(
                    subtitle,
                    style: AppText.secondary.copyWith(
                      color: AppColors.textMuted,
                    ),
                  ),
              ],
            ),
          ),
          child,
        ],
      ),
    );
  }
}

// 사업자 정보
// TODO: 운영사가 정해지면 문구를 채운다
// TODO: 약관 화면이 생기면 연결한다
class _Footer extends StatelessWidget {
  const new();

  @override
  Widget build(BuildContext context) {
    final small = AppText.badge.copyWith(color: AppColors.textSecondary);
    final muted = AppText.badge.copyWith(
      fontWeight: FontWeight.w400,
      color: AppColors.textMuted,
    );

    return Padding(
      padding: EdgeInsets.fromLTRB(AppSpace.gutter, 40, AppSpace.gutter, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 10,
        children: [
          Text(
            '[운영사명] 사업자 정보',
            style: AppText.secondaryMedium.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
          Wrap(
            spacing: 14,
            runSpacing: 4,
            children: [
              Text('서비스 이용약관', style: small),
              Text(
                '개인정보처리방침',
                style: small.copyWith(fontWeight: FontWeight.w700),
              ),
              Text('위치기반서비스 이용약관', style: small),
            ],
          ),
          Text(
            '즐겨찾는 가게는 선결제 장부를 디지털로 옮겨 자주 오는 손님 관리를 돕는 서비스예요. '
            '결제한 금액은 결제사를 통해 가게로 바로 전달되며, 통신판매중개자인 [운영사명]은 '
            '상품·거래 정보와 거래(환불, 채무불이행 포함)에 대해 책임지지 않아요.',
            style: muted.copyWith(height: 1.6),
          ),
          Text('© 2026 [운영사명]', style: muted),
        ],
      ),
    );
  }
}
