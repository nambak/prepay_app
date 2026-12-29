import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/tokens.dart';
import '../../core/widgets/primary_button.dart';
import '../view_models/group_create_view_model.dart';
import 'create_done_view.dart';
import 'create_name_step.dart';
import 'create_relation_step.dart';
import 'invitee_picker_view.dart';

// 그룹 만들기. 단계마다 진행 막대와 제목, 하단 버튼이 바뀐다
class GroupCreateScreen extends StatelessWidget {
  const new({super.key, required this.viewModel});

  final GroupCreateViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: viewModel,
      builder: (context, _) {
        final step = viewModel.step;
        final done = step == CreateStep.done;
        final first = step == CreateStep.name;

        // 2·3단계의 뒤로 가기는 앞 단계로 간다. 보내는 동안에는 닫지 않는다
        // 닫아도 요청은 계속 가서, 그만둔 줄 알았는데 그룹이 생길 수 있다
        return PopScope(
          canPop: (first || done) && !viewModel.submitting,
          onPopInvokedWithResult: (didPop, _) {
            if (!didPop && !viewModel.submitting) viewModel.back();
          },
          child: Scaffold(
            backgroundColor: AppColors.surface,
            appBar: done
                ? null
                : AppBar(
                    backgroundColor: AppColors.surface,
                    scrolledUnderElevation: 0,
                    centerTitle: true,
                    title: Text('그룹 만들기', style: AppText.cardTitle),
                  ),
            body: SafeArea(
              child: done
                  ? CreateDoneView(
                      group: viewModel.created!,
                      invited: viewModel.picker.selected,
                      myName: viewModel.myName,
                      // 목록이 번호를 받아 그 그룹을 연다
                      onOpen: () => context.pop(viewModel.created!.id),
                    )
                  : _Steps(viewModel),
            ),
          ),
        );
      },
    );
  }
}

// 1~3단계. 위에는 진행 막대와 제목, 아래에는 빨간 버튼
class _Steps extends StatelessWidget {
  const new(this.viewModel);

  final GroupCreateViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    final step = viewModel.step;
    final (label, title) = switch (step) {
      CreateStep.name => ('그룹 이름', '그룹 이름을\n정해 주세요'),
      CreateStep.relation => ('그룹 관계', '그룹원과는\n어떤 사이인가요?'),
      _ => ('그룹원 초대', '함께할 그룹원을\n초대해 주세요'),
    };
    final inviting = step == CreateStep.invite;
    final count = viewModel.picker.selected.length;

    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: EdgeInsets.fromLTRB(
              AppSpace.gutter,
              8,
              AppSpace.gutter,
              24,
            ),
            children: [
              // 글자가 같은 내용을 읽어 주므로 막대는 읽지 않는다
              ExcludeSemantics(
                child: Row(
                  spacing: 4,
                  children: [
                    for (var index = 0; index < 3; index++)
                      Expanded(
                        child: Container(
                          height: 4,
                          decoration: BoxDecoration(
                            color: index <= step.index
                                ? AppColors.textPrimary
                                : AppColors.border,
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              SizedBox(height: 8),
              Text(
                '${step.index + 1}/3 $label',
                style: AppText.secondaryMedium.copyWith(
                  color: AppColors.textMuted,
                ),
              ),
              Padding(
                padding: EdgeInsets.only(top: 28, bottom: 28),
                child: Text(title, style: AppText.title.copyWith(height: 1.4)),
              ),
              // 단계를 오갈 때 입력창을 새로 만들도록 key를 준다
              switch (step) {
                CreateStep.name => CreateNameStep(
                  key: ValueKey(step),
                  viewModel: viewModel,
                ),
                CreateStep.relation => CreateRelationStep(
                  key: ValueKey(step),
                  viewModel: viewModel,
                ),
                _ => InviteePickerView(
                  key: ValueKey(step),
                  picker: viewModel.picker,
                ),
              },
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
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 12,
            children: [
              if (viewModel.error case final error?)
                Text(
                  error,
                  style: AppText.secondary.copyWith(color: AppColors.danger),
                ),
              inviting
                  ? PrimaryButton(
                      label: count == 0 ? '그룹 만들기' : '$count명 초대하고 그룹 만들기',
                      onPressed: viewModel.canCreate ? viewModel.create : null,
                      loading: viewModel.submitting,
                    )
                  : PrimaryButton(
                      label: '다음',
                      onPressed: viewModel.canNext ? viewModel.next : null,
                    ),
            ],
          ),
        ),
      ],
    );
  }
}
