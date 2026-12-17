import 'package:material_ui/material_ui.dart';

import '../../../domain/models/store.dart';
import '../../core/icons.dart';
import '../../core/tokens.dart';
import '../../core/widgets/primary_button.dart';
import '../../core/widgets/segmented_switch.dart';

// 업종 선택 시트. 적용하면 고른 업종 id를 돌려주고, 그냥 닫으면 null
Future<Set<int>?> showCategorySheet(
  BuildContext context, {
  required List<StoreCategory> categories,
  required Set<int> selected,
  required StoreSection section,
}) => showModalBottomSheet<Set<int>>(
  context: context,
  // 글자를 키우면 시트가 길어져서 화면 높이까지 쓸 수 있게 한다
  isScrollControlled: true,
  useSafeArea: true,
  builder: (_) => CategorySheet(
    categories: categories,
    selected: selected,
    section: section,
  ),
);

// FOOD·LIFE 탭을 오가며 여러 업종을 고른다. 초기화는 시트 안에서 고른 것만 비운다
class CategorySheet extends StatefulWidget {
  const new({
    super.key,
    required this.categories,
    required this.selected,
    required this.section,
  });

  final List<StoreCategory> categories;
  final Set<int> selected; // 지금 적용된 업종
  final StoreSection section; // 처음 보여 줄 탭

  @override
  State<CategorySheet> createState() => _CategorySheetState();
}

class _CategorySheetState extends State<CategorySheet> {
  // 시트를 여는 동안만 쓰는 값. 지금 적용된 것에서 시작한다
  late final _selected = {...widget.selected};
  late var _section = widget.section;

  void _toggle(int id) => setState(() {
    if (!_selected.remove(id)) _selected.add(id);
  });

  @override
  Widget build(BuildContext context) {
    final count = _selected.length;

    return SafeArea(
      top: false,
      child: Padding(
        padding: EdgeInsets.fromLTRB(AppSpace.gutter, 0, AppSpace.gutter, 12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 14,
          children: [
            // 업종이 많거나 글자가 크면 적용하기 버튼 위를 민다
            Flexible(
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: 14,
                  children: [
                    Row(
                      children: [
                        Expanded(child: Text('업종 선택', style: AppText.section)),
                        TextButton.icon(
                          onPressed: () => setState(_selected.clear),
                          icon: SvgIcon(AppIcons.refresh, size: 16),
                          label: Text('초기화', style: AppText.label),
                          style: TextButton.styleFrom(
                            foregroundColor: AppColors.textSecondary,
                            minimumSize: Size.square(AppSize.touchTarget),
                          ),
                        ),
                      ],
                    ),
                    SegmentedSwitch(
                      options: [
                        for (final section in StoreSection.values)
                          (section, section.label),
                      ],
                      selected: _section,
                      onChanged: (section) =>
                          setState(() => _section = section),
                    ),
                    _CategoryGrid(
                      [
                        for (final category in widget.categories)
                          if (category.section == _section) category,
                      ],
                      selected: _selected,
                      onToggle: _toggle,
                    ),
                  ],
                ),
              ),
            ),
            PrimaryButton(
              label: count == 0 ? '적용하기' : '$count개 적용하기',
              onPressed: () => Navigator.pop(context, _selected),
            ),
          ],
        ),
      ),
    );
  }
}

// 3열. 글자를 키우면 칩이 세로로 늘고, 한 줄의 칩은 높이를 맞춘다
class _CategoryGrid extends StatelessWidget {
  const new(this.categories, {required this.selected, required this.onToggle});

  final List<StoreCategory> categories;
  final Set<int> selected;
  final ValueChanged<int> onToggle;

  @override
  Widget build(BuildContext context) {
    return Column(
      spacing: 8,
      children: [
        for (var start = 0; start < categories.length; start += 3)
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 8,
              children: [
                for (var i = start; i < start + 3; i++)
                  Expanded(
                    child: i < categories.length
                        ? _CategoryChip(
                            categories[i].name,
                            selected: selected.contains(categories[i].id),
                            onPressed: () => onToggle(categories[i].id),
                          )
                        : SizedBox(),
                  ),
              ],
            ),
          ),
      ],
    );
  }
}

// 고른 칩은 잉크 바탕에 흰 글자와 체크
class _CategoryChip extends StatelessWidget {
  const new(this.name, {required this.selected, required this.onPressed});

  final String name;
  final bool selected;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final color = selected ? AppColors.surface : AppColors.textPrimary;

    return Semantics(
      container: true,
      button: true,
      selected: selected,
      child: Material(
        color: selected ? AppColors.textPrimary : AppColors.bgField,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          onTap: onPressed,
          borderRadius: BorderRadius.circular(12),
          child: Container(
            constraints: BoxConstraints(minHeight: AppSize.touchTarget),
            padding: EdgeInsets.symmetric(horizontal: 8, vertical: 6),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              spacing: 4,
              children: [
                if (selected)
                  SvgIcon(
                    AppIcons.check,
                    size: 14,
                    strokeWidth: 2.4,
                    color: color,
                  ),
                Flexible(
                  child: Text(
                    name,
                    textAlign: TextAlign.center,
                    style: AppText.labelMedium.copyWith(color: color),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
