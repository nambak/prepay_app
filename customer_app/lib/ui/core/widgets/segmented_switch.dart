import 'package:material_ui/material_ui.dart';

import '../tokens.dart';

// 둘 이상 중 하나를 고르는 전환(월별 | 연도별, FOOD | LIFE). 회색 바탕 안에서 고른 칸만 흰색으로
// 눌리는 높이는 바탕 높이(44)와 같고, 흰 칸은 그 안에 36으로 그린다
class SegmentedSwitch<T> extends StatelessWidget {
  const new({
    super.key,
    required this.options,
    required this.selected,
    required this.onChanged,
  });

  final List<(T, String)> options; // (값, 글자)
  final T selected;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 4),
      decoration: BoxDecoration(
        color: AppColors.bgField,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          for (final (value, label) in options)
            Expanded(
              child: Semantics(
                container: true,
                button: true,
                selected: value == selected,
                child: InkWell(
                  onTap: () => onChanged(value),
                  child: Padding(
                    padding: EdgeInsets.symmetric(vertical: 4),
                    child: Container(
                      constraints: BoxConstraints(minHeight: 36),
                      alignment: Alignment.center,
                      decoration: value == selected
                          ? BoxDecoration(
                              color: AppColors.surface,
                              borderRadius: BorderRadius.circular(9),
                            )
                          : null,
                      child: Text(
                        label,
                        style: value == selected
                            ? AppText.label.copyWith(
                                fontWeight: FontWeight.w700,
                              )
                            : AppText.labelMedium.copyWith(
                                color: AppColors.textSecondary,
                              ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
