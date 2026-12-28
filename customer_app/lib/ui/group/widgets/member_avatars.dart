import 'package:material_ui/material_ui.dart';

import '../../core/tokens.dart';

// 그룹원 이름의 첫 글자를 원에 넣어 겹쳐 놓은 줄. names에 없는 그룹원 수는 +N으로 보여 준다
class MemberAvatars extends StatelessWidget {
  const new(this.names, {super.key, required this.total});

  final List<String> names;
  final int total; // 전체 그룹원 수

  static const _size = 32.0;
  static const _step = 24.0; // 원 하나가 옆 원을 8만큼 덮는다

  @override
  Widget build(BuildContext context) {
    final more = total - names.length;
    final labels = [
      for (final name in names) name.characters.first,
      if (more > 0) '+$more',
    ];

    // 이름은 옆 글자가 읽어 주므로 원은 읽지 않는다
    return ExcludeSemantics(
      // 원 크기가 정해져 있어 글자를 키우지 않는다
      child: MediaQuery.withNoTextScaling(
        child: SizedBox(
          width: _step * (labels.length - 1) + _size,
          height: _size,
          child: Stack(
            children: [
              for (final (index, label) in labels.indexed)
                Positioned(
                  left: _step * index,
                  child: Container(
                    width: _size,
                    height: _size,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      // +N 원은 조금 더 진한 회색
                      color: label.startsWith('+')
                          ? AppColors.border
                          : AppColors.bgField,
                      shape: BoxShape.circle,
                      border: Border.all(color: AppColors.surface, width: 2),
                    ),
                    child: Text(
                      label,
                      style: AppText.secondary.copyWith(
                        fontWeight: FontWeight.w700,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
