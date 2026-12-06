import 'package:material_ui/material_ui.dart';

import '../../../data/repositories/saved_repository.dart';
import '../../../domain/models/saved.dart';
import '../../../domain/models/store.dart';
import '../../core/icons.dart';
import '../../core/tokens.dart';
import '../../core/widgets/primary_button.dart';
import 'list_name_dialog.dart';

// 리스트 고르기 시트. 완료하면 고른 리스트를, 그냥 닫으면 null을 불러온다
// 저장 상태를 받은 뒤에만 연다
Future<Set<int>?> showSaveListSheet(
  BuildContext context, {
  required SavedRepository savedRepository,
  required StoreSummary store,
}) => showModalBottomSheet<Set<int>>(
  context: context,
  isScrollControlled: true,
  useSafeArea: true,
  builder: (_) => _SaveListSheet(savedRepository, store),
);

class _SaveListSheet extends StatefulWidget {
  const new(this.savedRepository, this.store);

  final SavedRepository savedRepository;
  final StoreSummary store;

  @override
  State<_SaveListSheet> createState() => _SaveListSheetState();
}

class _SaveListSheetState extends State<_SaveListSheet> {
  // 지금 담긴 리스트가 체크된 채로 연다
  late final _selected = {...widget.savedRepository.listIdsOf(widget.store.id)};

  void _toggle(int listId) => setState(() {
    if (!_selected.remove(listId)) _selected.add(listId);
  });

  // 만든 리스트는 체크된 채로 시트에 생긴다. 시트를 그냥 닫아도 리스트는 남는다
  Future<void> _create() => showListNameDialog(
    context,
    title: '새 리스트',
    action: '만들기',
    maxLength: widget.savedRepository.limits!.nameLength,
    submit: (name) async {
      final list = await widget.savedRepository.createList(name);
      if (!mounted) return;
      setState(() => _selected.add(list.id));
    },
  );

  @override
  Widget build(BuildContext context) {
    final repository = widget.savedRepository;

    return SafeArea(
      top: false,
      child: Padding(
        padding: EdgeInsets.fromLTRB(AppSpace.gutter, 0, AppSpace.gutter, 12),
        child: ListenableBuilder(
          listenable: repository,
          builder: (context, _) {
            // 로그아웃하면 limits가 비고, 시트가 닫히기 전에 한 번 더 그려질 수 있다
            final limits = repository.limits;
            if (limits == null) return SizedBox.shrink();
            final listCount = limits.listCount;
            final full = repository.lists.length >= listCount;

            return Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // 리스트가 많거나 글자가 크면 완료 버튼 위를 민다
                Flexible(
                  child: SingleChildScrollView(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text('담을 리스트', style: AppText.section),
                        SizedBox(height: 4),
                        Text(
                          '${widget.store.name} · 여러 리스트에 담을 수 있어요',
                          style: AppText.label.copyWith(
                            color: AppColors.textMuted,
                          ),
                        ),
                        SizedBox(height: 16),
                        for (final list in repository.lists) ...[
                          _ListRow(
                            list,
                            checked: _selected.contains(list.id),
                            onTap: () => _toggle(list.id),
                          ),
                          Divider(
                            height: 1,
                            thickness: 1,
                            color: AppColors.borderInner,
                          ),
                        ],
                        TextButton.icon(
                          onPressed: full ? null : _create,
                          icon: SvgIcon(
                            AppIcons.plus,
                            size: 20,
                            strokeWidth: 2,
                          ),
                          label: Text('새 리스트 만들기', style: AppText.inputMedium),
                          style: TextButton.styleFrom(
                            foregroundColor: AppColors.textPrimary,
                            alignment: Alignment.centerLeft,
                            padding: EdgeInsets.zero,
                            minimumSize: Size.fromHeight(48),
                          ),
                        ),
                        if (full)
                          Text(
                            '리스트는 $listCount개까지 만들 수 있어요',
                            style: AppText.secondary.copyWith(
                              color: AppColors.textMuted,
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
                SizedBox(height: 16),
                PrimaryButton(
                  label: '완료',
                  onPressed: () => Navigator.pop(context, _selected),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

// 리스트 한 줄. 화면 읽기 프로그램은 이름·가게 수·체크를 한 번에 읽는다
class _ListRow extends StatelessWidget {
  const new(this.list, {required this.checked, required this.onTap});

  final SavedList list;
  final bool checked;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return CheckboxListTile(
      value: checked,
      onChanged: (_) => onTap(),
      activeColor: AppColors.textPrimary,
      contentPadding: EdgeInsets.zero,
      minTileHeight: 56,
      title: Text(list.name, style: AppText.inputMedium),
      subtitle: Text(
        list.storeCount == 0 ? '가게 없음' : '가게 ${list.storeCount}곳',
        style: AppText.secondary.copyWith(color: AppColors.textMuted),
      ),
    );
  }
}
