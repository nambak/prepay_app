import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../data/repositories/saved_repository.dart';
import '../../../domain/models/store.dart';
import '../../../routing/routes.dart';
import '../../core/tokens.dart';
import '../../core/widgets/app_card.dart';
import '../../saved/widgets/bookmark_button.dart';
import 'store_row.dart';

// 가게 줄 카드. 줄을 누르면 가게 상세가 열리고, 끝에 저장 버튼이 있다
class StoreList extends StatelessWidget {
  const new(
    this.stores, {
    super.key,
    required this.savedRepository,
    this.ranked = false,
  });

  final List<StoreSummary> stores;
  final SavedRepository savedRepository;
  final bool ranked; // 줄 앞에 순위 숫자를 붙인다. 홈의 할인율 높은 가게

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: EdgeInsets.symmetric(horizontal: AppSpace.gutter),
      child: Column(
        children: [
          for (final (index, store) in stores.indexed) ...[
            if (index > 0) Divider(height: 1, color: AppColors.borderInner),
            Row(
              spacing: 8,
              children: [
                if (ranked)
                  SizedBox(
                    width: 22,
                    // 화면 읽기 프로그램이 섹션 제목과 붙여 읽지 않게 따로 묶는다
                    child: Semantics(
                      container: true,
                      child: Text(
                        '${index + 1}',
                        semanticsLabel: '${index + 1}위',
                        textAlign: TextAlign.center,
                        style: AppText.cardTitle,
                      ),
                    ),
                  ),
                Expanded(
                  child: StoreRow(
                    store,
                    onTap: () => context.push(Routes.store(store.id)),
                    trailing: BookmarkButton(
                      store,
                      savedRepository: savedRepository,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
