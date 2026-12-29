import 'package:material_ui/material_ui.dart';

import '../../../domain/models/group.dart';
import '../../core/tokens.dart';
import '../../core/widgets/primary_button.dart';
import '../../core/widgets/receipt_row.dart';
import '../group_labels.dart';
import 'group_icon.dart';

// 그룹 만들기 완료. 만든 그룹과 초대한 회원을 보여 준다
class CreateDoneView extends StatelessWidget {
  const new({
    super.key,
    required this.group,
    required this.invited,
    required this.myName,
    required this.onOpen,
  });

  final Group group;
  final List<FoundUser> invited;
  final String? myName;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final muted = AppText.secondary.copyWith(color: AppColors.textMuted);

    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: EdgeInsets.fromLTRB(
              AppSpace.gutter,
              64,
              AppSpace.gutter,
              24,
            ),
            children: [
              Center(
                child: GroupIcon(group.color, size: 72, radius: AppRadius.card),
              ),
              SizedBox(height: 24),
              Text(
                group.name,
                textAlign: TextAlign.center,
                style: AppText.title,
              ),
              Text(
                '그룹을 만들었어요',
                textAlign: TextAlign.center,
                style: AppText.title,
              ),
              SizedBox(height: 36),
              Container(
                padding: EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                decoration: BoxDecoration(
                  color: AppColors.bgField,
                  borderRadius: BorderRadius.circular(AppRadius.card),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: 16,
                  children: [
                    Text(
                      '초대한 그룹원',
                      style: AppText.labelMedium.copyWith(
                        color: AppColors.textMuted,
                      ),
                    ),
                    _MemberLine(
                      myName ?? '나',
                      trailing: Text('나 · 그룹장', style: muted),
                    ),
                    for (final user in invited)
                      _MemberLine(
                        user.name,
                        trailing: Container(
                          padding: EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.surface,
                            borderRadius: BorderRadius.circular(
                              AppRadius.badge,
                            ),
                          ),
                          child: Text(
                            '초대 보냄',
                            style: AppText.badge.copyWith(
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              Padding(
                padding: EdgeInsets.fromLTRB(20, 20, 20, 0),
                child: ReceiptRow(
                  '관계',
                  relationName(group.relation, group.relationLabel),
                ),
              ),
              SizedBox(height: 20),
              Text(
                "그룹은 '즐겨찾는 가게 › 그룹'에서 관리할 수 있어요",
                textAlign: TextAlign.center,
                style: muted,
              ),
            ],
          ),
        ),
        Padding(
          padding: EdgeInsets.fromLTRB(
            AppSpace.gutter,
            12,
            AppSpace.gutter,
            12,
          ),
          child: PrimaryButton(label: '그룹으로 가기', onPressed: onOpen),
        ),
      ],
    );
  }
}

class _MemberLine extends StatelessWidget {
  const new(this.name, {required this.trailing});

  final String name;
  final Widget trailing;

  @override
  Widget build(BuildContext context) {
    return Row(
      spacing: 12,
      children: [
        Expanded(child: Text(name, style: AppText.bodyMedium)),
        trailing,
      ],
    );
  }
}
