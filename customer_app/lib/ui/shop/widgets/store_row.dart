import 'package:material_ui/material_ui.dart';

import '../../../domain/models/store.dart';
import '../../core/tokens.dart';
import '../../core/widgets/discount_badge.dart';
import '../../core/widgets/store_thumb.dart';

class StoreRow extends StatelessWidget {
  const new(this.store, {super.key, required this.onTap, this.trailing});

  final StoreSummary store;
  final VoidCallback onTap;
  final Widget? trailing; // 줄 오른쪽. 줄을 누르는 것과 따로 눌린다

  @override
  Widget build(BuildContext context) {
    final rate = store.maxDiscountRate;

    return Row(
      spacing: 4,
      children: [
        Expanded(
          child: InkWell(
            onTap: onTap,
            // 글자를 키우면 줄도 높아진다
            child: Container(
              constraints: BoxConstraints(minHeight: 104),
              padding: EdgeInsets.symmetric(vertical: 12),
              child: Row(
                spacing: 14,
                children: [
                  StoreThumb(
                    store.kind,
                    size: 68,
                    radius: AppRadius.chip,
                    iconSize: 30,
                  ),
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: 3,
                      children: [
                        Text(
                          store.name,
                          style: AppText.inputBold,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        Text(
                          store.kind.label,
                          style: AppText.secondary.copyWith(
                            color: AppColors.textMuted,
                          ),
                        ),
                        if (rate != null && rate > 0)
                          Padding(
                            padding: EdgeInsets.only(top: 3),
                            child: DiscountBadge('최대 $rate%'),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        ?trailing,
      ],
    );
  }
}
