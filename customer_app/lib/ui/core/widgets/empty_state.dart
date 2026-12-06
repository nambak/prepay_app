import 'package:material_ui/material_ui.dart';

import '../icons.dart';
import '../tokens.dart';

// 보여 줄 것이 없을 때: 아이콘, 제목, 설명, 필요하면 보조 버튼
class EmptyState extends StatelessWidget {
  const new(
    this.title,
    this.message, {
    super.key,
    this.icon = AppIcons.receipt,
    this.actionLabel,
    this.onAction,
  });

  final String title;
  final String? message;
  final String icon;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final message = this.message;
    final actionLabel = this.actionLabel;
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: AppSpace.gutter, vertical: 48),
      child: Column(
        spacing: 8,
        children: [
          Container(
            width: 64,
            height: 64,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: AppColors.surface,
              shape: BoxShape.circle,
            ),
            child: SvgIcon(
              icon,
              size: 28,
              color: AppColors.iconMuted,
              strokeWidth: 1.7,
            ),
          ),
          Text(title, textAlign: TextAlign.center, style: AppText.inputBold),
          if (message != null)
            Text(
              message,
              textAlign: TextAlign.center,
              style: AppText.secondary.copyWith(color: AppColors.textMuted),
            ),
          if (actionLabel != null)
            Padding(
              padding: EdgeInsets.only(top: 6),
              child: TextButton(
                onPressed: onAction,
                style: TextButton.styleFrom(
                  minimumSize: Size(0, AppSize.touchTarget),
                  padding: EdgeInsets.symmetric(horizontal: 16),
                  backgroundColor: AppColors.surface,
                  foregroundColor: AppColors.textPrimary,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppRadius.buttonSm),
                  ),
                ),
                child: Text(actionLabel, style: AppText.labelMedium),
              ),
            ),
        ],
      ),
    );
  }
}
