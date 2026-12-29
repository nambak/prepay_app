import 'package:material_ui/material_ui.dart';

import '../../../domain/models/group.dart';
import '../../core/icons.dart';
import '../../core/tokens.dart';
import '../group_labels.dart';

// 그룹 색을 바탕으로 한 아이콘 칸
class GroupIcon extends StatelessWidget {
  const new(
    this.color, {
    super.key,
    this.size = 48,
    this.radius = AppRadius.field,
  });

  final GroupColor color;
  final double size;
  final double radius;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: color.color,
        borderRadius: BorderRadius.circular(radius),
      ),
      child: SvgIcon(
        AppIcons.people,
        size: size / 2,
        color: AppColors.textPrimary,
      ),
    );
  }
}
