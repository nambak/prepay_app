import 'package:material_ui/material_ui.dart';

import '../../../domain/models/group.dart';
import '../../core/tokens.dart';
import '../../core/widgets/app_card.dart';
import '../group_labels.dart';
import 'group_icon.dart';
import 'member_avatars.dart';

// 내 그룹 카드. 누르면 그 그룹으로 간다
class GroupCard extends StatelessWidget {
  const new(this.group, {super.key, required this.onTap});

  final Group group;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final muted = AppText.secondary.copyWith(color: AppColors.textMuted);

    return AppCard(
      padding: EdgeInsets.all(20),
      child: InkWell(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 16,
          children: [
            Row(
              spacing: 12,
              children: [
                GroupIcon(group.color),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 2,
                    children: [
                      Text(group.name, style: AppText.cardTitle),
                      Text(
                        '${relationName(group.relation, group.relationLabel)} · ${group.memberCount}명',
                        style: muted,
                      ),
                    ],
                  ),
                ),
              ],
            ),
            Row(
              spacing: 10,
              children: [
                MemberAvatars(group.memberNames, total: group.memberCount),
                Expanded(child: Text(membersSummary(group), style: muted)),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
