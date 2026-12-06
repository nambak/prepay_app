import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../data/repositories/saved_repository.dart';
import '../../../domain/models/saved.dart';
import '../../../routing/routes.dart';
import '../../core/icons.dart';
import '../../core/tokens.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/app_tab_bar.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/load_error.dart';
import '../../shop/widgets/store_row.dart';
import 'bookmark_button.dart';

// 저장한 가게. 칩으로 리스트를 고르면 그 리스트에 담은 가게만 보인다
class SavedScreen extends StatefulWidget {
  const new({super.key, required this.savedRepository});

  final SavedRepository savedRepository;

  @override
  State<SavedScreen> createState() => _SavedScreenState();
}

class _SavedScreenState extends State<SavedScreen> {
  // 고른 리스트. null이면 전체
  int? _listId;

  SavedRepository get _repository => widget.savedRepository;

  @override
  void initState() {
    super.initState();
    _repository.ensureLoaded();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      bottomNavigationBar: AppTabBar(current: AppTab.saved),
      body: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: EdgeInsets.fromLTRB(AppSpace.gutter, 8, 8, 0),
              // 화면 제목이라 내 가게처럼 글자를 1.3배까지만 키운다
              child: MediaQuery.withClampedTextScaling(
                maxScaleFactor: 1.3,
                child: SizedBox(
                  height: AppSize.appBar,
                  child: Row(
                    children: [
                      Expanded(child: Text('저장한 가게', style: AppText.title)),
                      IconButton(
                        onPressed: () => context.push(Routes.savedLists),
                        tooltip: '저장 리스트 관리',
                        icon: SvgIcon(
                          AppIcons.settings,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            Expanded(
              child: ListenableBuilder(
                listenable: _repository,
                builder: (context, _) {
                  if (!_repository.loaded) {
                    return _repository.failed
                        ? LoadError(
                            '저장한 가게를 불러오지 못했어요',
                            onRetry: _repository.load,
                          )
                        : Center(child: CircularProgressIndicator());
                  }

                  final stores = _repository.stores;
                  // 고른 리스트를 지웠으면 전체로 보인다
                  final listId = _repository.lists
                      .where((list) => list.id == _listId)
                      .firstOrNull
                      ?.id;
                  final shown = listId == null
                      ? stores
                      : [
                          for (final saved in stores)
                            if (saved.listIds.contains(listId)) saved,
                        ];

                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _ListChips(
                        lists: _repository.lists,
                        storeCount: stores.length,
                        selected: listId,
                        onSelect: (id) => setState(() => _listId = id),
                      ),
                      Expanded(
                        child: ListView(
                          padding: EdgeInsets.only(bottom: 24),
                          children: [
                            if (stores.isEmpty)
                              EmptyState(
                                '아직 저장한 가게가 없어요',
                                '가게찾기에서 저장 버튼을 눌러 보세요',
                                icon: AppIcons.bookmark,
                                actionLabel: '가게 찾기',
                                onAction: () => context.go(Routes.shop),
                              )
                            else if (shown.isEmpty)
                              EmptyState(
                                '이 리스트에 담은 가게가 없어요',
                                null,
                                icon: AppIcons.bookmark,
                              )
                            else
                              _SavedStores(shown, savedRepository: _repository),
                          ],
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// 리스트 칩 줄. 넘치면 가로로 민다
class _ListChips extends StatelessWidget {
  const new({
    required this.lists,
    required this.storeCount,
    required this.selected,
    required this.onSelect,
  });

  final List<SavedList> lists;
  final int storeCount; // 전체 칩의 가게 수
  final int? selected;
  final ValueChanged<int?> onSelect;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: EdgeInsets.fromLTRB(AppSpace.gutter, 4, AppSpace.gutter, 0),
      child: Row(
        spacing: 8,
        children: [
          _ListChip(
            '전체 $storeCount',
            selected: selected == null,
            onTap: () => onSelect(null),
          ),
          for (final list in lists)
            _ListChip(
              '${list.name} ${list.storeCount}',
              selected: selected == list.id,
              onTap: () => onSelect(list.id),
            ),
        ],
      ),
    );
  }
}

class _ListChip extends StatelessWidget {
  const new(this.label, {required this.selected, required this.onTap});

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      selected: selected,
      child: InkWell(
        onTap: onTap,
        // 칩은 36이고, 위아래를 더해 누르는 영역을 44로 한다
        child: Padding(
          padding: EdgeInsets.symmetric(
            vertical: (AppSize.touchTarget - AppSize.chip) / 2,
          ),
          child: Container(
            constraints: BoxConstraints(minHeight: AppSize.chip),
            padding: EdgeInsets.symmetric(horizontal: 14),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: selected ? AppColors.textPrimary : AppColors.surface,
              borderRadius: BorderRadius.circular(AppRadius.chip),
            ),
            child: Text(
              label,
              style: AppText.labelMedium.copyWith(
                color: selected ? AppColors.surface : AppColors.textPrimary,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// 안내, 가게 수, 가게 줄
class _SavedStores extends StatelessWidget {
  const new(this.stores, {required this.savedRepository});

  final List<SavedStore> stores;
  final SavedRepository savedRepository;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: EdgeInsets.only(top: 16),
          child: AppCard(
            radius: AppRadius.cardSm,
            padding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Row(
              spacing: 10,
              children: [
                SvgIcon(
                  AppIcons.bookmark,
                  size: 18,
                  color: AppColors.textMuted,
                ),
                Expanded(
                  child: Text(
                    '저장 버튼을 길게 누르면 담을 리스트를 고를 수 있어요',
                    style: AppText.secondary.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        Padding(
          padding: EdgeInsets.fromLTRB(AppSpace.gutter, 12, AppSpace.gutter, 4),
          child: Text.rich(
            TextSpan(
              children: [
                TextSpan(text: '가게 '),
                TextSpan(
                  text: '${stores.length}',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
                TextSpan(text: '곳'),
              ],
            ),
            style: AppText.label.copyWith(color: AppColors.textMuted),
          ),
        ),
        AppCard(
          padding: EdgeInsets.symmetric(horizontal: AppSpace.gutter),
          child: Column(
            children: [
              for (final (index, saved) in stores.indexed) ...[
                if (index > 0) Divider(height: 1, color: AppColors.borderInner),
                StoreRow(
                  saved.store,
                  onTap: () => context.push(Routes.store(saved.store.id)),
                  trailing: BookmarkButton(
                    saved.store,
                    savedRepository: savedRepository,
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}
