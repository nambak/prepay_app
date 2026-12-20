import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../domain/models/point.dart';
import '../../../routing/routes.dart';
import '../../core/format.dart';
import '../../core/icons.dart';
import '../../core/tokens.dart';
import '../../core/widgets/app_card.dart';

// 홈의 포인트 카드. 쓸 수 있는 포인트와 아낀 금액. 누르면 내 가게
class PointSummaryCard extends StatelessWidget {
  const new({super.key, required this.name, required this.wallet});

  final String name;
  final Wallet wallet;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: EdgeInsets.zero,
      child: Semantics(
        button: true,
        child: InkWell(
          onTap: () => context.go(Routes.wallet),
          borderRadius: BorderRadius.circular(AppRadius.cardLg),
          child: Padding(
            padding: EdgeInsets.all(20),
            child: Row(
              spacing: 14,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 2,
                    children: [
                      Text(
                        '$name 님의 포인트',
                        style: AppText.label.copyWith(
                          color: AppColors.textSecondary,
                        ),
                      ),
                      // 글자를 키워 카드 폭을 넘으면 잔액을 줄여서 한 줄에 넣는다
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.baseline,
                          textBaseline: TextBaseline.alphabetic,
                          spacing: 2,
                          children: [
                            Text(
                              formatNumber(wallet.total),
                              style: AppText.title.copyWith(
                                fontFeatures: tabularFigures,
                              ),
                            ),
                            Text('P', style: AppText.inputBold),
                          ],
                        ),
                      ),
                      Text(
                        '가게 ${wallet.stores.length}곳에서 '
                        '${formatNumber(wallet.savedWon)}원 아꼈어요',
                        style: AppText.secondary.copyWith(
                          color: AppColors.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  // 글자를 키우면 칩도 함께 커진다
                  constraints: BoxConstraints(minHeight: 40),
                  padding: EdgeInsets.fromLTRB(14, 8, 10, 8),
                  decoration: BoxDecoration(
                    color: AppColors.bgField,
                    borderRadius: BorderRadius.circular(AppRadius.field),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    spacing: 2,
                    children: [
                      Text('내 가게', style: AppText.labelMedium),
                      SvgIcon(
                        AppIcons.chevronRight,
                        size: 16,
                        color: AppColors.iconMuted,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
