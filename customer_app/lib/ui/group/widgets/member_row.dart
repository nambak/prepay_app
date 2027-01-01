import 'package:material_ui/material_ui.dart';

import '../../../domain/models/group.dart';
import '../../core/format.dart';
import '../../core/icons.dart';
import '../../core/tokens.dart';
import '../../core/widgets/app_badge.dart';

// 그룹원 한 줄. 초대 중인 회원은 흐린 이름과 '초대 보냄'으로 보여 준다
class MemberRow extends StatelessWidget {
  const new(this.member, {super.key});

  final GroupMember member;

  @override
  Widget build(BuildContext context) {
    final muted = AppText.secondary.copyWith(color: AppColors.textMuted);

    return Container(
      constraints: BoxConstraints(minHeight: 64),
      padding: EdgeInsets.symmetric(vertical: 8),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: AppColors.borderInner)),
      ),
      child: Row(
        spacing: 12,
        children: [
          // 이름은 옆 글자가 읽어 주므로 원은 읽지 않는다
          ExcludeSemantics(
            // 원 크기가 정해져 있어 글자를 키우지 않는다
            child: MediaQuery.withNoTextScaling(
              child: Container(
                width: 40,
                height: 40,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: AppColors.bgField,
                  shape: BoxShape.circle,
                ),
                child: Text(
                  member.name.characters.first,
                  style: AppText.secondary.copyWith(
                    fontWeight: FontWeight.w700,
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
            ),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 1,
              children: [
                // 글자를 키우면 '나'와 '그룹장'이 다음 줄로 넘어간다
                Wrap(
                  spacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      member.name,
                      style: AppText.inputMedium.copyWith(
                        color: member.joined ? null : AppColors.textSecondary,
                      ),
                    ),
                    if (member.isMe) AppBadge('나'),
                    if (member.isOwner)
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        spacing: 3,
                        children: [
                          SvgIcon(
                            AppIcons.crown,
                            size: 14,
                            color: AppColors.pointServiceText,
                            strokeWidth: 2,
                          ),
                          Text(
                            '그룹장',
                            style: AppText.badge.copyWith(
                              fontWeight: FontWeight.w400,
                              color: AppColors.textMuted,
                            ),
                          ),
                        ],
                      ),
                  ],
                ),
                if (member.phone case final phone?)
                  Text(
                    phone,
                    style: muted.copyWith(fontFeatures: tabularFigures),
                  ),
              ],
            ),
          ),
          if (!member.joined) AppBadge('초대 보냄'),
        ],
      ),
    );
  }
}
