import 'package:material_ui/material_ui.dart';

import '../../../domain/models/group.dart';
import '../../core/icons.dart';
import '../../core/tokens.dart';
import '../../core/widgets/labeled_field.dart';
import '../group_labels.dart';
import '../view_models/group_create_view_model.dart';
import 'group_field.dart';
import 'group_icon.dart';

// 그룹 만들기 1단계. 이름과 색을 정하고, 목록에서 어떻게 보일지 미리 보여 준다
class CreateNameStep extends StatefulWidget {
  const new({super.key, required this.viewModel});

  final GroupCreateViewModel viewModel;

  @override
  State<CreateNameStep> createState() => _CreateNameStepState();
}

class _CreateNameStepState extends State<CreateNameStep> {
  // 뒤 단계에서 돌아오면 넣어 둔 이름으로 시작한다
  late final _name = TextEditingController(text: widget.viewModel.name);

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = widget.viewModel;
    final label = AppText.labelMedium.copyWith(color: AppColors.textSecondary);
    final muted = AppText.secondary.copyWith(color: AppColors.textMuted);
    final name = viewModel.name.trim();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        LabeledField(
          label: '그룹 이름',
          child: TextField(
            controller: _name,
            maxLength: Group.nameLength,
            textInputAction: TextInputAction.done,
            onChanged: viewModel.setName,
            decoration: groupFieldDecoration(
              hintText: '그룹 이름',
              helperText: '그룹원 모두에게 보이는 이름이에요',
            ),
          ),
        ),
        SizedBox(height: 24),
        Text('그룹 색', style: label),
        SizedBox(height: 12),
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          runSpacing: 8,
          children: [
            for (final color in GroupColor.values)
              _ColorDot(
                color,
                selected: color == viewModel.color,
                onTap: () => viewModel.setColor(color),
              ),
          ],
        ),
        SizedBox(height: 32),
        Container(
          padding: EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          decoration: BoxDecoration(
            color: AppColors.bgField,
            borderRadius: BorderRadius.circular(AppRadius.card),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 12,
            children: [
              Text('목록에서 이렇게 보여요', style: AppText.secondaryMedium.merge(muted)),
              Row(
                spacing: 12,
                children: [
                  GroupIcon(viewModel.color),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: 2,
                      children: [
                        // 이름을 쓰기 전에는 흐린 글자로 자리를 보여 준다
                        Text(
                          name.isEmpty ? '그룹 이름' : name,
                          style: name.isEmpty
                              ? AppText.cardTitle.copyWith(
                                  color: AppColors.iconMuted,
                                )
                              : AppText.cardTitle,
                        ),
                        Text(
                          viewModel.myName == null
                              ? '그룹장'
                              : '${viewModel.myName} · 그룹장',
                          style: muted,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}

// 색 하나를 고르는 원. 고른 색에는 테두리와 체크가 생긴다
class _ColorDot extends StatelessWidget {
  const new(this.color, {required this.selected, required this.onTap});

  final GroupColor color;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: color.label,
      button: true,
      selected: selected,
      child: InkWell(
        onTap: onTap,
        customBorder: CircleBorder(),
        child: Container(
          width: AppSize.touchTarget + 8,
          height: AppSize.touchTarget + 8,
          padding: EdgeInsets.all(2),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(
              color: selected ? AppColors.textPrimary : AppColors.surface,
              width: 2,
            ),
          ),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: color.color,
              shape: BoxShape.circle,
            ),
            child: selected
                ? Center(
                    child: SvgIcon(
                      AppIcons.check,
                      size: 20,
                      color: AppColors.textPrimary,
                      strokeWidth: 2.2,
                    ),
                  )
                : null,
          ),
        ),
      ),
    );
  }
}
