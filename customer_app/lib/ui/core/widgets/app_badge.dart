import 'package:material_ui/material_ui.dart';

import '../format.dart';
import '../tokens.dart';

// 작은 글자 배지: '나', '결제 완료', 'D-3'. 색을 주지 않으면 회색
class AppBadge extends StatelessWidget {
  const new(
    this.text, {
    super.key,
    this.background = AppColors.bgField,
    this.color = AppColors.textSecondary,
  });

  final String text;
  final Color background;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(AppRadius.badge),
      ),
      child: Text(
        text,
        // 숫자가 바뀌어도 배지 폭이 흔들리지 않게 한다
        style: AppText.badge.copyWith(
          color: color,
          fontFeatures: tabularFigures,
        ),
      ),
    );
  }
}
