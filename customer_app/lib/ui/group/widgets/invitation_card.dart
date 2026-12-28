import 'package:material_ui/material_ui.dart';

import '../../../domain/models/group.dart';
import '../../core/tokens.dart';
import '../../core/widgets/app_card.dart';
import '../group_labels.dart';

// 초대받은 그룹 카드. 거절과 수락
class InvitationCard extends StatelessWidget {
  const new(
    this.invitation, {
    super.key,
    required this.onAccept,
    required this.onDecline,
  });

  final GroupInvitation invitation;

  // 보내는 동안에는 null이라 누를 수 없다
  final VoidCallback? onAccept;
  final VoidCallback? onDecline;

  @override
  Widget build(BuildContext context) {
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(AppRadius.buttonSm),
    );
    final size = Size(0, AppSize.buttonSm);
    final padding = EdgeInsets.symmetric(horizontal: 20);

    return AppCard(
      padding: EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(invitation.name, style: AppText.cardTitle),
          SizedBox(height: 2),
          Text(
            '${relationName(invitation.relation, invitation.relationLabel)} · ${invitation.inviterName} 님이 초대했어요',
            style: AppText.secondary.copyWith(color: AppColors.textMuted),
          ),
          SizedBox(height: 16),
          Align(
            alignment: Alignment.centerRight,
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                FilledButton(
                  onPressed: onDecline,
                  style: FilledButton.styleFrom(
                    minimumSize: size,
                    padding: padding,
                    backgroundColor: AppColors.bgField,
                    foregroundColor: AppColors.textPrimary,
                    shape: shape,
                  ),
                  // 초대가 여러 개여도 어느 그룹의 버튼인지 읽어 준다
                  child: Text(
                    '거절',
                    semanticsLabel: '${invitation.name} 초대 거절',
                    style: AppText.bodyMedium,
                  ),
                ),
                FilledButton(
                  onPressed: onAccept,
                  style: FilledButton.styleFrom(
                    minimumSize: size,
                    padding: padding,
                    backgroundColor: AppColors.textPrimary,
                    foregroundColor: AppColors.surface,
                    shape: shape,
                  ),
                  child: Text(
                    '수락',
                    semanticsLabel: '${invitation.name} 초대 수락',
                    style: AppText.bodyBold,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
