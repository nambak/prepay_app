import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/tokens.dart';
import '../../core/widgets/primary_button.dart';
import '../view_models/group_invite_view_model.dart';
import 'invitee_picker_view.dart';

// 그룹원 초대. 회원을 찾아 고르고 초대를 보낸다
class GroupInviteScreen extends StatelessWidget {
  const new({super.key, required this.viewModel});

  final GroupInviteViewModel viewModel;

  // 초대했으면 true를 돌려주며 닫는다. 그룹원 목록이 받아서 다시 불러온다
  Future<void> _invite(BuildContext context) async {
    if (await viewModel.invite() && context.mounted) context.pop(true);
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: viewModel,
      builder: (context, _) {
        final count = viewModel.picker.selected.length;

        // 보내는 동안에는 닫지 않는다. 닫아도 요청은 계속 간다
        return PopScope(
          canPop: !viewModel.submitting,
          child: Scaffold(
            backgroundColor: AppColors.surface,
            appBar: AppBar(
              backgroundColor: AppColors.surface,
              scrolledUnderElevation: 0,
              centerTitle: true,
              title: Text('그룹원 초대', style: AppText.cardTitle),
            ),
            body: SafeArea(
              child: Column(
                children: [
                  Expanded(
                    child: ListView(
                      padding: EdgeInsets.fromLTRB(
                        AppSpace.gutter,
                        8,
                        AppSpace.gutter,
                        24,
                      ),
                      children: [InviteePickerView(picker: viewModel.picker)],
                    ),
                  ),
                  Padding(
                    padding: EdgeInsets.fromLTRB(
                      AppSpace.gutter,
                      12,
                      AppSpace.gutter,
                      12,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      spacing: 12,
                      children: [
                        if (viewModel.error case final error?)
                          Text(
                            error,
                            style: AppText.secondary.copyWith(
                              color: AppColors.danger,
                            ),
                          ),
                        PrimaryButton(
                          label: count == 0 ? '초대하기' : '$count명 초대하기',
                          onPressed: viewModel.canInvite
                              ? () => _invite(context)
                              : null,
                          loading: viewModel.submitting,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
