import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../domain/models/group.dart';
import '../../../routing/routes.dart';
import '../../core/icons.dart';
import '../../core/tokens.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/app_tab_bar.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/load_error.dart';
import '../../wallet_pay/widgets/wallet_header.dart';
import '../view_models/groups_view_model.dart';
import 'group_card.dart';
import 'invitation_card.dart';

// 그룹 목록. 초대받은 그룹과 내 그룹
class GroupsScreen extends StatelessWidget {
  const new({super.key, required this.viewModel});

  final GroupsViewModel viewModel;

  // 다른 화면에 다녀오면 다시 불러온다. 그룹을 만들었거나 그룹이 바뀌었을 수 있다
  Future<void> _open(BuildContext context, String location) async {
    final createdId = await context.push<int>(location);
    viewModel.load();
    if (createdId != null && context.mounted) {
      await _open(context, Routes.group(createdId));
    }
  }

  Future<void> _answer(
    BuildContext context,
    Future<bool> Function(GroupInvitation) answer,
    GroupInvitation invitation,
    String failure,
  ) async {
    final messenger = ScaffoldMessenger.of(context);
    if (await answer(invitation)) return;
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(failure)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      bottomNavigationBar: AppTabBar(current: AppTab.wallet),
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            WalletHeader(groups: true),
            Expanded(
              child: ListenableBuilder(
                listenable: viewModel,
                builder: (context, _) {
                  final groups = viewModel.groups;
                  if (groups == null) {
                    return viewModel.failed
                        ? LoadError('그룹을 불러오지 못했어요.', onRetry: viewModel.load)
                        : Center(child: CircularProgressIndicator());
                  }

                  return ListView(
                    padding: EdgeInsets.only(top: 8, bottom: 24),
                    children: [
                      _Intro(
                        count: groups.groups.length,
                        onCreate: () => _open(context, Routes.groupNew),
                      ),
                      if (groups.invited.isNotEmpty)
                        Padding(
                          padding: EdgeInsets.fromLTRB(
                            AppSpace.gutter,
                            24,
                            AppSpace.gutter,
                            0,
                          ),
                          child: Text(
                            '초대받은 그룹 ${groups.invited.length}',
                            style: AppText.secondaryMedium.copyWith(
                              color: AppColors.textMuted,
                            ),
                          ),
                        ),
                      for (final invitation in groups.invited)
                        Padding(
                          padding: EdgeInsets.only(top: 8),
                          child: InvitationCard(
                            invitation,
                            onAccept: viewModel.isAnswering(invitation.id)
                                ? null
                                : () => _answer(
                                    context,
                                    viewModel.accept,
                                    invitation,
                                    '수락하지 못했어요. 다시 해 주세요',
                                  ),
                            onDecline: viewModel.isAnswering(invitation.id)
                                ? null
                                : () => _answer(
                                    context,
                                    viewModel.decline,
                                    invitation,
                                    '거절하지 못했어요. 다시 해 주세요',
                                  ),
                          ),
                        ),
                      SizedBox(height: 12),
                      for (final group in groups.groups)
                        Padding(
                          padding: EdgeInsets.only(top: 12),
                          child: GroupCard(
                            group,
                            onTap: () => _open(context, Routes.group(group.id)),
                          ),
                        ),
                      if (groups.groups.isEmpty && groups.invited.isEmpty)
                        EmptyState(
                          '아직 그룹이 없어요',
                          message: '그룹을 만들고 그룹원을 초대해 보세요',
                          icon: AppIcons.people,
                        ),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// 소개 카드. 내 그룹 수와 그룹 만들기
class _Intro extends StatelessWidget {
  const new({required this.count, required this.onCreate});

  final int count;
  final VoidCallback onCreate;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            '함께 쓰면 더 든든해요',
            style: AppText.label.copyWith(color: AppColors.textSecondary),
          ),
          SizedBox(height: 2),
          Text('활동 중인 그룹 $count개', style: AppText.title),
          SizedBox(height: 16),
          FilledButton.icon(
            onPressed: onCreate,
            icon: SvgIcon(AppIcons.plus, size: 18, strokeWidth: 2.2),
            label: Text('그룹 만들기', style: AppText.inputBold),
            style: FilledButton.styleFrom(
              minimumSize: Size.fromHeight(AppSize.buttonSm),
              backgroundColor: AppColors.buttonRed,
              foregroundColor: AppColors.surface,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppRadius.buttonSm),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
