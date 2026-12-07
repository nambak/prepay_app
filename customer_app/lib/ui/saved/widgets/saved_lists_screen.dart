import 'package:material_ui/material_ui.dart';

import '../../../data/repositories/saved_repository.dart';
import '../../../domain/models/saved.dart';
import '../../core/icons.dart';
import '../../core/tokens.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/load_error.dart';
import '../../core/widgets/primary_button.dart';
import '../../core/widgets/secondary_button.dart';
import 'list_name_dialog.dart';

// 저장 리스트 관리. 리스트마다 이름 바꾸기와 지우기, 아래에 새 리스트 만들기
class SavedListsScreen extends StatelessWidget {
  const new({super.key, required this.savedRepository});

  final SavedRepository savedRepository;

  Future<void> _create(BuildContext context, SavedLimits limits) =>
      showListNameDialog(
        context,
        title: '새 리스트',
        action: '만들기',
        maxLength: limits.nameLength,
        submit: savedRepository.createList,
      );

  Future<void> _rename(
    BuildContext context,
    SavedLimits limits,
    SavedList list,
  ) => showListNameDialog(
    context,
    title: '리스트 이름 바꾸기',
    action: '바꾸기',
    initial: list.name,
    maxLength: limits.nameLength,
    submit: (name) => savedRepository.renameList(list.id, name),
  );

  Future<void> _delete(BuildContext context, SavedList list) => showDialog(
    context: context,
    builder: (_) =>
        _DeleteDialog(list, delete: () => savedRepository.deleteList(list.id)),
  );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: AppColors.bgPage,
        scrolledUnderElevation: 0,
        centerTitle: true,
        title: Text('저장 리스트 관리', style: AppText.cardTitle),
      ),
      body: ListenableBuilder(
        listenable: savedRepository,
        builder: (context, _) {
          // 저장한 가게 화면에서 받는 중이거나 받지 못했을 때도 열 수 있다
          final limits = savedRepository.limits;
          if (limits == null) {
            return savedRepository.failed
                ? LoadError('저장 리스트를 불러오지 못했어요', onRetry: savedRepository.load)
                : Center(child: CircularProgressIndicator());
          }

          final lists = savedRepository.lists;
          final full = lists.length >= limits.listCount;

          return ListView(
            padding: EdgeInsets.only(top: 12, bottom: 24),
            children: [
              AppCard(
                padding: EdgeInsets.fromLTRB(20, 8, 8, 8),
                child: Column(
                  children: [
                    for (final (index, list) in lists.indexed) ...[
                      if (index > 0)
                        Divider(height: 1, color: AppColors.borderInner),
                      _ListRow(
                        list,
                        // 아이콘 칸 색은 리스트 순서대로 돌려 쓴다
                        tone: AppTone.values[index % AppTone.values.length],
                        onRename: () => _rename(context, limits, list),
                        onDelete: list.isDefault
                            ? null
                            : () => _delete(context, list),
                      ),
                    ],
                  ],
                ),
              ),
              Padding(
                padding: EdgeInsets.fromLTRB(
                  AppSpace.cardMargin,
                  12,
                  AppSpace.cardMargin,
                  0,
                ),
                child: TextButton.icon(
                  onPressed: full ? null : () => _create(context, limits),
                  icon: SvgIcon(AppIcons.plus, size: 20, strokeWidth: 2),
                  label: Text('새 리스트 만들기', style: AppText.inputMedium),
                  style: TextButton.styleFrom(
                    minimumSize: Size.fromHeight(AppSize.field),
                    backgroundColor: AppColors.surface,
                    foregroundColor: AppColors.textPrimary,
                    disabledBackgroundColor: AppColors.surface,
                    disabledForegroundColor: AppColors.iconMuted,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppRadius.button),
                    ),
                  ),
                ),
              ),
              if (full)
                Padding(
                  padding: EdgeInsets.fromLTRB(
                    AppSpace.gutter,
                    8,
                    AppSpace.gutter,
                    0,
                  ),
                  child: Text(
                    '리스트는 ${limits.listCount}개까지 만들 수 있어요',
                    style: AppText.secondary.copyWith(
                      color: AppColors.textMuted,
                    ),
                  ),
                ),
              _HowToSave(),
              _Notes(),
            ],
          );
        },
      ),
    );
  }
}

// 리스트 한 줄. 줄 자체는 누르는 곳이 아니다. 기본 리스트는 지울 수 없어서 휴지통 자리를 비워 둔다
class _ListRow extends StatelessWidget {
  const new(
    this.list, {
    required this.tone,
    required this.onRename,
    required this.onDelete,
  });

  final SavedList list;
  final AppTone tone;
  final VoidCallback onRename;
  final VoidCallback? onDelete; // 기본 리스트는 null

  @override
  Widget build(BuildContext context) {
    final onDelete = this.onDelete;

    return ConstrainedBox(
      constraints: BoxConstraints(minHeight: 64),
      child: Row(
        spacing: 12,
        children: [
          Container(
            width: 40,
            height: 40,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: tone.bg,
              borderRadius: BorderRadius.circular(AppRadius.field),
            ),
            child: SvgIcon(AppIcons.bookmark, size: 20, color: tone.fg),
          ),
          Expanded(
            child: Padding(
              padding: EdgeInsets.symmetric(vertical: 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 2,
                children: [
                  Row(
                    spacing: 6,
                    children: [
                      Flexible(
                        child: Text(list.name, style: AppText.inputBold),
                      ),
                      if (list.isDefault)
                        Container(
                          padding: EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.bgField,
                            borderRadius: BorderRadius.circular(
                              AppRadius.badge,
                            ),
                          ),
                          child: Text(
                            '기본',
                            style: AppText.badge.copyWith(
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ),
                    ],
                  ),
                  Text(
                    list.storeCount == 0 ? '가게 없음' : '가게 ${list.storeCount}곳',
                    style: AppText.secondary.copyWith(
                      color: AppColors.textMuted,
                    ),
                  ),
                ],
              ),
            ),
          ),
          IconButton(
            onPressed: onRename,
            tooltip: '${list.name} 이름 바꾸기',
            icon: SvgIcon(AppIcons.edit, size: 20, color: AppColors.textMuted),
          ),
          if (onDelete == null)
            SizedBox(width: kMinInteractiveDimension)
          else
            IconButton(
              onPressed: onDelete,
              tooltip: '${list.name} 지우기',
              icon: SvgIcon(
                AppIcons.trash,
                size: 20,
                color: AppColors.textMuted,
              ),
            ),
        ],
      ),
    );
  }
}

// 리스트 지우기 확인. 지우는 동안은 창 안에서 기다리고 닫히지 않는다
// 지우지 못하면 창을 닫고 토스트로 알린다
class _DeleteDialog extends StatefulWidget {
  const new(this.list, {required this.delete});

  final SavedList list;
  final Future<void> Function() delete;

  @override
  State<_DeleteDialog> createState() => _DeleteDialogState();
}

class _DeleteDialogState extends State<_DeleteDialog> {
  bool _deleting = false;

  Future<void> _delete() async {
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _deleting = true);
    try {
      await widget.delete();
    } catch (error) {
      debugPrint('리스트 지우기 실패: $error');
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text('지우지 못했어요. 다시 해 주세요.')));
    }
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_deleting,
      child: Dialog(
        backgroundColor: AppColors.surface,
        insetPadding: EdgeInsets.symmetric(horizontal: 40),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.cardLg),
        ),
        child: Padding(
          padding: EdgeInsets.fromLTRB(20, 28, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                "'${widget.list.name}' 리스트를\n지울까요?",
                style: AppText.section.copyWith(height: 1.45),
              ),
              SizedBox(height: 8),
              Text(
                '이 리스트에만 담긴 가게는 기본 리스트에 남아요.',
                style: AppText.label.copyWith(
                  color: AppColors.textSecondary,
                  height: 1.55,
                ),
              ),
              SizedBox(height: 16),
              Row(
                spacing: 8,
                children: [
                  Expanded(
                    child: SecondaryButton(
                      label: '취소',
                      // 지우는 동안은 PopScope가 막는다
                      onPressed: () => Navigator.maybePop(context),
                    ),
                  ),
                  Expanded(
                    flex: 2,
                    child: PrimaryButton(
                      label: '지우기',
                      loading: _deleting,
                      onPressed: _delete,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// 리스트에 가게를 담는 방법
class _HowToSave extends StatelessWidget {
  const new();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(top: 24),
      child: AppCard(
        radius: AppRadius.card,
        padding: EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 12,
          children: [
            Text('리스트에 가게를 담으려면', style: AppText.inputBold),
            _Step('1', '가게의 저장 버튼을 길게 눌러요', '가게찾기, 가게 상세, 저장한 가게 어디서든 돼요'),
            _Step('2', '담을 리스트를 골라요', '한 가게를 여러 리스트에 담을 수 있어요'),
          ],
        ),
      ),
    );
  }
}

class _Step extends StatelessWidget {
  const new(this.number, this.title, this.description);

  final String number;
  final String title;
  final String description;

  @override
  Widget build(BuildContext context) {
    return Row(
      spacing: 12,
      children: [
        // 순서는 줄 순서로 알 수 있어서 읽지 않는다
        ExcludeSemantics(
          child: Container(
            constraints: BoxConstraints(minWidth: 32, minHeight: 32),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: AppColors.bgField,
              shape: BoxShape.circle,
            ),
            child: Text(
              number,
              style: AppText.label.copyWith(fontWeight: FontWeight.w700),
            ),
          ),
        ),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 2,
            children: [
              Text(title, style: AppText.bodyMedium),
              Text(
                description,
                style: AppText.secondary.copyWith(color: AppColors.textMuted),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

// 알아두면 좋아요
class _Notes extends StatelessWidget {
  const new();

  static const _notes = [
    '기본 리스트는 이름만 바꿀 수 있고 지울 수 없어요.',
    '리스트를 지우면 그 리스트에만 담긴 가게는 기본 리스트에 남아요.',
  ];

  @override
  Widget build(BuildContext context) {
    final noteStyle = AppText.secondary.copyWith(
      color: AppColors.textMuted,
      height: 1.5,
    );

    return Padding(
      padding: EdgeInsets.fromLTRB(AppSpace.gutter, 20, AppSpace.gutter, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 8,
        children: [
          Text(
            '알아두면 좋아요',
            style: AppText.secondary.copyWith(
              fontWeight: FontWeight.w500,
              color: AppColors.textMuted,
            ),
          ),
          for (final note in _notes)
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 8,
              children: [
                Text('•', style: noteStyle),
                Expanded(child: Text(note, style: noteStyle)),
              ],
            ),
        ],
      ),
    );
  }
}
