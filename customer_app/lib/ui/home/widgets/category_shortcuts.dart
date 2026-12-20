import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../domain/models/store.dart';
import '../../../routing/routes.dart';
import '../../core/icons.dart';
import '../../core/tokens.dart';
import '../../core/widgets/store_thumb.dart';

// 업종 바로가기. 아이콘 묶음을 누르면 가게찾기를 그 묶음의 업종으로 걸러서 열고, 전체는 거르지 않고 연다
class CategoryShortcuts extends StatelessWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
        AppSpace.cardMargin,
        16,
        AppSpace.cardMargin,
        0,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 4,
        children: [
          for (final kind in StoreKind.values)
            Expanded(
              child: _Shortcut(
                kind.label,
                icon: kind.icon,
                color: kind.tone.fg,
                location: Routes.shopOf(kind),
              ),
            ),
          Expanded(
            child: _Shortcut(
              '전체',
              icon: AppIcons.grid,
              color: AppColors.textSecondary,
              location: Routes.shop,
            ),
          ),
        ],
      ),
    );
  }
}

class _Shortcut extends StatelessWidget {
  const new(
    this.label, {
    required this.icon,
    required this.color,
    required this.location,
  });

  final String label;
  final String icon;
  final Color color;
  final String location;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      child: InkWell(
        onTap: () => context.go(location),
        borderRadius: BorderRadius.circular(AppRadius.chip),
        child: Padding(
          padding: EdgeInsets.symmetric(vertical: 4),
          child: Column(
            spacing: 6,
            children: [
              Container(
                width: 52,
                height: 52,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(AppRadius.chip),
                ),
                child: SvgIcon(icon, size: 26, color: color, strokeWidth: 1.6),
              ),
              Text(
                label,
                style: AppText.secondary,
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
