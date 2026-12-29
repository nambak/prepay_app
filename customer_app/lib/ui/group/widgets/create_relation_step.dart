import 'package:material_ui/material_ui.dart';

import '../../../domain/models/group.dart';
import '../../core/icons.dart';
import '../../core/tokens.dart';
import '../../core/widgets/labeled_field.dart';
import '../group_labels.dart';
import '../view_models/group_create_view_model.dart';
import 'group_field.dart';

// 그룹 만들기 2단계. 관계를 고르고, 직접 입력이면 관계 이름을 쓴다
class CreateRelationStep extends StatefulWidget {
  const new({super.key, required this.viewModel});

  final GroupCreateViewModel viewModel;

  @override
  State<CreateRelationStep> createState() => _CreateRelationStepState();
}

class _CreateRelationStepState extends State<CreateRelationStep> {
  late final _label = TextEditingController(
    text: widget.viewModel.relationLabel,
  );

  @override
  void dispose() {
    _label.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = widget.viewModel;
    final relations = GroupRelation.values;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // 두 개씩 한 줄
        for (var index = 0; index < relations.length; index += 2)
          Padding(
            padding: EdgeInsets.only(bottom: 8),
            child: Row(
              spacing: 8,
              children: [
                for (final relation in relations.skip(index).take(2))
                  Expanded(
                    child: _RelationButton(
                      relation,
                      selected: relation == viewModel.relation,
                      onTap: () => viewModel.setRelation(relation),
                    ),
                  ),
              ],
            ),
          ),
        SizedBox(height: 16),
        LabeledField(
          label: '직접 입력',
          child: TextField(
            controller: _label,
            enabled: viewModel.relation == GroupRelation.custom,
            maxLength: Group.relationLabelLength,
            textInputAction: TextInputAction.done,
            onChanged: viewModel.setRelationLabel,
            decoration: groupFieldDecoration(
              hintText: '최대 ${Group.relationLabelLength}자',
              helperText: "'직접 입력'을 고르면 관계 이름을 쓸 수 있어요",
            ),
          ),
        ),
      ],
    );
  }
}

class _RelationButton extends StatelessWidget {
  const new(this.relation, {required this.selected, required this.onTap});

  final GroupRelation relation;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      selected: selected,
      child: FilledButton(
        onPressed: onTap,
        style: FilledButton.styleFrom(
          minimumSize: Size.fromHeight(AppSize.button),
          padding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          backgroundColor: selected ? AppColors.textPrimary : AppColors.bgField,
          foregroundColor: selected ? AppColors.surface : AppColors.textPrimary,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.button),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          spacing: 6,
          children: [
            if (selected) SvgIcon(AppIcons.check, size: 18, strokeWidth: 2.2),
            Flexible(
              child: Text(
                relation.label,
                textAlign: TextAlign.center,
                style: selected ? AppText.inputBold : AppText.inputMedium,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
