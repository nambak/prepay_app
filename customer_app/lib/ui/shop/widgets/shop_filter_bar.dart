import 'package:material_ui/material_ui.dart';

import '../../../domain/models/store.dart';
import '../../core/icons.dart';
import '../../core/tokens.dart';

// 가게찾기의 업종 필터 버튼과 칩 줄
// 시트에서 업종을 골라 적용하면 칩 대신 필터 버튼이 눌린 모양
class ShopFilterBar extends StatelessWidget {
  const new({
    super.key,
    required this.section,
    required this.categoryCount,
    required this.onSectionChanged,
    required this.onFilterPressed,
  });

  final StoreSection? section; // All이면 null
  final int categoryCount; // 시트에서 적용한 업종 수
  final ValueChanged<StoreSection?> onSectionChanged;
  final VoidCallback onFilterPressed;

  @override
  Widget build(BuildContext context) {
    final filtered = categoryCount > 0;

    return Padding(
      padding: EdgeInsets.fromLTRB(16, 16, 12, 0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 8,
        children: [
          IconButton(
            onPressed: onFilterPressed,
            tooltip: filtered ? '업종 필터, $categoryCount개 선택됨' : '업종 필터',
            style: IconButton.styleFrom(
              backgroundColor: filtered
                  ? AppColors.textPrimary
                  : AppColors.surface,
              fixedSize: Size.square(AppSize.touchTarget),
            ),
            icon: SvgIcon(
              AppIcons.filter,
              size: 20,
              color: filtered ? AppColors.surface : AppColors.textPrimary,
            ),
          ),
          Expanded(
            child: Wrap(
              spacing: 6,
              children: [
                for (final (value, label) in [
                  (null, 'All'),
                  for (final section in StoreSection.values)
                    (section, section.label),
                ])
                  _SectionChip(
                    label,
                    selected: !filtered && value == section,
                    onPressed: () => onSectionChanged(value),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// 눌린 칩은 잉크 바탕에 흰 글자. 눌리는 높이는 44이고, 칩은 그 안에 36으로 그린다
class _SectionChip extends StatelessWidget {
  const new(this.label, {required this.selected, required this.onPressed});

  final String label;
  final bool selected;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      button: true,
      selected: selected,
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(AppRadius.chip),
        child: Padding(
          padding: EdgeInsets.symmetric(vertical: 4),
          child: Container(
            constraints: BoxConstraints(minHeight: AppSize.chip),
            padding: EdgeInsets.symmetric(horizontal: 14),
            decoration: BoxDecoration(
              color: selected ? AppColors.textPrimary : AppColors.surface,
              borderRadius: BorderRadius.circular(AppRadius.chip),
            ),
            child: Center(
              widthFactor: 1,
              child: Text(
                label,
                style: AppText.labelMedium.copyWith(
                  color: selected ? AppColors.surface : AppColors.textPrimary,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
