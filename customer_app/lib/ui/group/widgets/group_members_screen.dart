import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../routing/routes.dart';
import '../../core/icons.dart';
import '../../core/tokens.dart';
import '../../core/widgets/load_error.dart';
import '../view_models/group_members_view_model.dart';
import 'member_row.dart';

// 그룹원 목록. 그룹장에게는 '초대'가 보인다
class GroupMembersScreen extends StatelessWidget {
  const new({super.key, required this.viewModel});

  final GroupMembersViewModel viewModel;

  // 초대하고 돌아오면 다시 불러온다
  Future<void> _invite(BuildContext context) async {
    final invited = await context.push<bool>(
      Routes.groupInvite(viewModel.groupId),
    );
    if (invited ?? false) viewModel.load();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: viewModel,
      builder: (context, _) {
        final members = viewModel.members;
        final joined = viewModel.joinedCount;

        return Scaffold(
          backgroundColor: AppColors.surface,
          appBar: AppBar(
            backgroundColor: AppColors.surface,
            scrolledUnderElevation: 0,
            centerTitle: true,
            title: Text(
              members == null ? '활동 그룹원' : '활동 그룹원 $joined',
              style: AppText.cardTitle,
            ),
            actions: [
              if (viewModel.canInvite)
                TextButton.icon(
                  onPressed: () => _invite(context),
                  icon: SvgIcon(AppIcons.plus, size: 18, strokeWidth: 2),
                  label: Text('초대', style: AppText.bodyMedium),
                  style: TextButton.styleFrom(
                    minimumSize: Size(0, AppSize.touchTarget),
                    foregroundColor: AppColors.textPrimary,
                  ),
                ),
            ],
          ),
          body: members == null
              ? viewModel.failed
                    ? LoadError('그룹원을 불러오지 못했어요.', onRetry: viewModel.load)
                    : Center(child: CircularProgressIndicator())
              : ListView(
                  padding: EdgeInsets.fromLTRB(
                    AppSpace.gutter,
                    8,
                    AppSpace.gutter,
                    24,
                  ),
                  children: [
                    // 초대한 뒤에 불러오지 못하면 아래 목록은 초대하기 전 그대로다
                    if (viewModel.failed)
                      Padding(
                        padding: EdgeInsets.symmetric(vertical: 8),
                        child: LoadError(
                          '그룹원을 새로 불러오지 못했어요.',
                          onRetry: viewModel.load,
                        ),
                      ),
                    Padding(
                      padding: EdgeInsets.symmetric(vertical: 4),
                      child: Text(
                        '그룹장 1명 · 그룹원 ${joined - 1}명',
                        style: AppText.secondaryMedium.copyWith(
                          color: AppColors.textMuted,
                        ),
                      ),
                    ),
                    for (final member in members) MemberRow(member),
                  ],
                ),
        );
      },
    );
  }
}
