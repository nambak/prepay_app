// 가게 카드 아래 '포인트 상세' 접고 펴기

import 'package:material_ui/material_ui.dart';

import '../../../domain/models/point.dart';
import '../../core/format.dart';
import '../../core/icons.dart';
import '../../core/tokens.dart';
import '../../core/widgets/point_dot.dart';

class PointDetail extends StatelessWidget {
  const new(
    this.store, {
    super.key,
    required this.expanded,
    required this.onToggle,
  });

  final StoreWallet store;
  final bool expanded;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: AppColors.borderInner)),
      ),
      child: Column(
        children: [
          Semantics(
            button: true,
            expanded: expanded,
            child: InkWell(
              onTap: onToggle,
              // 높이는 최솟값이라 큰 글자에서 늘어난다
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: 48),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        '포인트 상세',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                    SvgIcon(
                      expanded ? AppIcons.chevronUp : AppIcons.chevronDown,
                      size: 20,
                      color: AppColors.textMuted,
                      strokeWidth: 2,
                    ),
                  ],
                ),
              ),
            ),
          ),
          if (expanded)
            Column(
              spacing: 12,
              children: [
                for (final item in store.items)
                  Row(
                    spacing: 8,
                    children: [
                      PointDot(item.type),
                      // 글자를 키워 한 줄에 들어가지 않으면 기한과 포인트가 다음 줄로 내려간다
                      Expanded(
                        child: Wrap(
                          alignment: WrapAlignment.spaceBetween,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          spacing: 8,
                          children: [
                            Text(
                              item.type.label,
                              style: AppText.label.copyWith(
                                color: AppColors.textSecondary,
                              ),
                            ),
                            Wrap(
                              crossAxisAlignment: WrapCrossAlignment.center,
                              spacing: 8,
                              children: [
                                if (item.daysLeft case final daysLeft?)
                                  _Badge('D-$daysLeft'),
                                // 포인트 칸 폭을 맞춰서 기한 배지가 세로로 줄을 맞춘다
                                ConstrainedBox(
                                  constraints: BoxConstraints(minWidth: 96),
                                  child: Text(
                                    formatNumber(item.amount),
                                    textAlign: TextAlign.right,
                                    style: AppText.labelMedium.copyWith(
                                      fontFeatures: tabularFigures,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
              ],
            ),
        ],
      ),
    );
  }
}

class _Badge extends StatelessWidget {
  const new(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: AppColors.bgField,
        borderRadius: BorderRadius.circular(AppRadius.badge),
      ),
      child: Text(
        text,
        style: AppText.badge.copyWith(color: AppColors.textSecondary),
      ),
    );
  }
}
