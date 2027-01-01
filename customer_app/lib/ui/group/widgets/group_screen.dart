import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../domain/models/group.dart';
import '../../../routing/routes.dart';
import '../../core/icons.dart';
import '../../core/tokens.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/load_error.dart';
import '../view_models/group_view_model.dart';
import 'member_avatars.dart';

// 그룹 상세. 그룹원 줄 아래에 그룹이 함께 쓰는 포인트가 온다
class GroupScreen extends StatelessWidget {
  const new({super.key, required this.viewModel});

  final GroupViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: viewModel,
      builder: (context, _) {
        final group = viewModel.group;

        return Scaffold(
          appBar: AppBar(
            backgroundColor: AppColors.bgPage,
            scrolledUnderElevation: 0,
            centerTitle: true,
            title: Text(group?.name ?? '', style: AppText.cardTitle),
          ),
          body: group == null
              ? viewModel.failed
                    ? LoadError('그룹을 불러오지 못했어요.', onRetry: viewModel.load)
                    : Center(child: CircularProgressIndicator())
              : ListView(
                  padding: EdgeInsets.only(top: 8, bottom: 24),
                  children: [
                    _Members(group),
                    EmptyState('아직 함께 쓰는 포인트가 없어요', icon: AppIcons.coin),
                  ],
                ),
        );
      },
    );
  }
}

// 그룹원의 머리글자와 그룹원 수. 수를 누르면 그룹원 목록으로 간다
class _Members extends StatelessWidget {
  const new(this.group);

  final Group group;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: AppSpace.gutter),
      child: Row(
        spacing: 2,
        children: [
          MemberAvatars(group.memberNames, total: group.memberCount),
          TextButton.icon(
            onPressed: () => context.push(Routes.groupMembers(group.id)),
            iconAlignment: IconAlignment.end,
            icon: SvgIcon(
              AppIcons.chevronRight,
              size: 18,
              color: AppColors.iconMuted,
              strokeWidth: 2,
            ),
            label: Text('${group.memberCount}명', style: AppText.bodyBold),
            style: TextButton.styleFrom(
              minimumSize: Size(0, AppSize.touchTarget),
              padding: EdgeInsets.symmetric(horizontal: 8),
              foregroundColor: AppColors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}
