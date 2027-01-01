import 'package:material_ui/material_ui.dart';

import '../tokens.dart';
import 'app_badge.dart';

// 할인 배지: '최대 20%', '5% 할인'
class DiscountBadge extends StatelessWidget {
  const new(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    return AppBadge(
      text,
      background: AppColors.discountBg,
      color: AppColors.discountText,
    );
  }
}
