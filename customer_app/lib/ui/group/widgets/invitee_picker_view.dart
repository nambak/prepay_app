import 'package:material_ui/material_ui.dart';

import '../../../domain/models/group.dart';
import '../../core/format.dart';
import '../../core/icons.dart';
import '../../core/tokens.dart';
import '../../core/widgets/labeled_field.dart';
import '../view_models/invitee_picker.dart';
import 'group_field.dart';

// 연락처와 이름으로 회원을 찾고, 초대할 회원을 고르고, 유의사항에 동의한다
class InviteePickerView extends StatefulWidget {
  const new({super.key, required this.picker});

  final InviteePicker picker;

  @override
  State<InviteePickerView> createState() => _InviteePickerViewState();
}

class _InviteePickerViewState extends State<InviteePickerView> {
  late final _phone = TextEditingController(text: widget.picker.phone);
  late final _name = TextEditingController(text: widget.picker.name);

  @override
  void dispose() {
    _phone.dispose();
    _name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final picker = widget.picker;
    final muted = AppText.secondary.copyWith(color: AppColors.textMuted);
    final found = picker.found;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        LabeledField(
          label: '연락처',
          child: TextField(
            controller: _phone,
            keyboardType: TextInputType.phone,
            textInputAction: TextInputAction.next,
            onChanged: picker.setPhone,
            decoration: groupFieldDecoration(hintText: '전화번호 전체 또는 뒤 4자리'),
          ),
        ),
        SizedBox(height: 12),
        LabeledField(
          label: '이름',
          child: TextField(
            controller: _name,
            textInputAction: TextInputAction.search,
            onChanged: picker.setName,
            onSubmitted: (_) => picker.search(),
            decoration: groupFieldDecoration(hintText: '뒤 4자리로 찾을 때 입력해 주세요'),
          ),
        ),
        SizedBox(height: 12),
        FilledButton.icon(
          onPressed: picker.canSearch ? picker.search : null,
          icon: SvgIcon(AppIcons.search, size: 18, strokeWidth: 2),
          label: Text('회원 찾기', style: AppText.bodyMedium),
          style: FilledButton.styleFrom(
            minimumSize: Size.fromHeight(AppSize.buttonSm),
            backgroundColor: AppColors.bgField,
            foregroundColor: AppColors.textPrimary,
            disabledBackgroundColor: AppColors.bgField,
            disabledForegroundColor: AppColors.iconMuted,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppRadius.buttonSm),
            ),
          ),
        ),
        if (picker.searchError case final error?)
          Padding(
            padding: EdgeInsets.only(top: 12),
            child: Text(
              error,
              style: AppText.secondary.copyWith(color: AppColors.danger),
            ),
          ),
        if (picker.selected.isNotEmpty)
          Padding(
            padding: EdgeInsets.only(top: 12),
            child: Wrap(
              spacing: 8,
              children: [
                for (final user in picker.selected)
                  _Chip(user, onRemove: () => picker.remove(user)),
              ],
            ),
          ),
        if (found != null && found.isEmpty)
          Padding(
            padding: EdgeInsets.only(top: 20),
            child: Text('찾는 회원이 없어요. 번호와 이름을 다시 확인해 주세요', style: muted),
          ),
        if (found != null && found.isNotEmpty) ...[
          Padding(
            padding: EdgeInsets.only(top: 20),
            child: Text(
              '찾은 회원 ${found.length}명',
              style: AppText.labelMedium.copyWith(color: AppColors.textMuted),
            ),
          ),
          for (final user in found)
            CheckboxListTile(
              value: picker.isSelected(user),
              // 이미 그룹에 있거나 초대한 회원은 고를 수 없다
              onChanged: user.invitable ? (_) => picker.toggle(user) : null,
              controlAffinity: ListTileControlAffinity.leading,
              contentPadding: EdgeInsets.zero,
              activeColor: AppColors.textPrimary,
              title: Text(user.name, style: AppText.bodyMedium),
              subtitle: Text(
                user.invitable ? user.phone : '이미 그룹원이거나 초대한 회원이에요',
                style: muted.copyWith(fontFeatures: tabularFigures),
              ),
            ),
        ],
        Divider(height: 24, color: AppColors.border),
        CheckboxListTile(
          value: picker.agreed,
          onChanged: (value) => picker.agree(value ?? false),
          controlAffinity: ListTileControlAffinity.leading,
          contentPadding: EdgeInsets.zero,
          activeColor: AppColors.textPrimary,
          title: Text('그룹 내용과 유의사항을 확인했어요 (필수)', style: AppText.body),
        ),
      ],
    );
  }
}

// 고른 회원. 누르면 고른 회원에서 뺀다
class _Chip extends StatelessWidget {
  const new(this.user, {required this.onRemove});

  final FoundUser user;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      // 옆 글자와 한 덩어리로 읽히지 않게 따로 묶는다
      container: true,
      label: '${user.name} 선택 빼기',
      button: true,
      child: InkWell(
        onTap: onRemove,
        // 보이는 칩은 36이고, 누르는 영역은 위아래로 넓혀 44를 맞춘다
        child: Padding(
          padding: EdgeInsets.symmetric(
            vertical: (AppSize.touchTarget - AppSize.chip) / 2,
          ),
          child: Container(
            constraints: BoxConstraints(minHeight: AppSize.chip),
            padding: EdgeInsets.fromLTRB(14, 6, 10, 6),
            decoration: BoxDecoration(
              color: AppColors.textPrimary,
              borderRadius: BorderRadius.circular(AppRadius.chip),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              spacing: 4,
              children: [
                // 이름은 위의 label이 읽어 준다
                Flexible(
                  child: ExcludeSemantics(
                    child: Text(
                      user.name,
                      style: AppText.labelMedium.copyWith(
                        color: AppColors.surface,
                      ),
                    ),
                  ),
                ),
                SvgIcon(
                  AppIcons.close,
                  size: 16,
                  color: AppColors.surface,
                  strokeWidth: 2,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
