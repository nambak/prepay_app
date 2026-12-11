import 'package:material_ui/material_ui.dart';

import '../../../data/repositories/saved_repository.dart';
import '../../../domain/models/store.dart';
import '../../core/icons.dart';
import '../../core/tokens.dart';
import 'save_list_sheet.dart';

// 가게 저장 버튼. 가게찾기 줄·가게 상세·저장한 가게가 같은 저장 상태를 본다
class BookmarkButton extends StatelessWidget {
  const new(
    this.store, {
    super.key,
    required this.savedRepository,
    this.size = AppSize.touchTarget,
  });

  final StoreSummary store;
  final SavedRepository savedRepository;
  final double size; // 누르는 영역. 가게 상세 하단은 56

  Future<void> _onTap(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    if (!await _loaded(messenger)) return;
    // 보내는 중에 다시 누르면 조용히 무시한다. 북마크가 그대로라 다시 누르면 된다
    if (savedRepository.isSending(store.id)) return;

    final before = savedRepository.listIdsOf(store.id);
    if (before.isEmpty) {
      _toast(
        messenger,
        '기본 리스트에 저장했어요',
        SnackBarAction(label: '리스트 바꾸기', onPressed: () => _pickLists(context)),
      );
      // 받은 뒤에는 서버가 만들어 둔 기본 리스트가 늘 있다
      await _setLists(messenger, {savedRepository.defaultList!.id});
    } else {
      _toastCanceled(messenger, before);
      await _setLists(messenger, {});
    }
  }

  // 저장 여부와 상관없이 시트를 연다
  Future<void> _onLongPress(BuildContext context) async {
    if (await _loaded(ScaffoldMessenger.of(context)) && context.mounted) {
      await _pickLists(context);
    }
  }

  // 저장 상태를 받기 전이거나 받지 못했으면 다시 받아 보기만 하고 false
  Future<bool> _loaded(ScaffoldMessengerState messenger) async {
    if (savedRepository.loaded) return true;
    if (!await savedRepository.ensureLoaded()) {
      _toast(messenger, '저장한 가게를 불러오지 못했어요. 다시 해 주세요.');
    }
    return false;
  }

  // 시트에서 고른 리스트로 담는다. 모두 풀면 저장 취소와 같다
  Future<void> _pickLists(BuildContext context) async {
    // 토스트 버튼을 누르기 전에 줄이 화면에서 사라졌으면 열지 않는다
    if (!context.mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    final before = savedRepository.listIdsOf(store.id);
    final listIds = await showSaveListSheet(
      context,
      savedRepository: savedRepository,
      store: store,
    );
    if (listIds == null || _toastIfSending(messenger)) return;
    if (listIds.isEmpty && before.isNotEmpty) {
      _toastCanceled(messenger, before);
    }
    await _setLists(messenger, listIds);
  }

  void _toastCanceled(ScaffoldMessengerState messenger, Set<int> before) =>
      _toast(messenger, '저장을 취소했어요', _undo(messenger, before));

  // 되돌리기는 빼기 전 리스트로 다시 담는다. 보내는 중이면 기다리라는 토스트에 같은 버튼을 단다
  SnackBarAction _undo(ScaffoldMessengerState messenger, Set<int> before) =>
      SnackBarAction(
        label: '되돌리기',
        onPressed: () {
          if (!_toastIfSending(messenger, _undo(messenger, before))) {
            _setLists(messenger, before);
          }
        },
      );

  // [되돌리기]와 '완료'는 누르면 닫혀서, 조용히 무시하면 된 줄 안다. 보내는 중이면 알리고 true
  bool _toastIfSending(
    ScaffoldMessengerState messenger, [
    SnackBarAction? action,
  ]) {
    if (!savedRepository.isSending(store.id)) return false;
    _toast(messenger, '아직 저장하는 중이에요. 잠시 뒤에 다시 해 주세요.', action);
    return true;
  }

  // 실패하면 저장소가 화면을 되돌려 두니, 여기서는 알리기만 한다
  Future<void> _setLists(
    ScaffoldMessengerState messenger,
    Set<int> listIds,
  ) async {
    try {
      await savedRepository.setLists(store, listIds);
    } catch (_) {
      _toast(messenger, '저장하지 못했어요. 다시 해 주세요.');
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: savedRepository,
      builder: (context, _) {
        final loaded = savedRepository.loaded;
        final saved = savedRepository.isSaved(store.id);
        return Semantics(
          button: true,
          // 받기 전에는 저장했는지 모르니 눌림 상태를 두지 않는다
          toggled: loaded ? saved : null,
          label: '${store.name} 저장',
          child: InkWell(
            onTap: () => _onTap(context),
            onLongPress: () => _onLongPress(context),
            child: SizedBox.square(
              dimension: size,
              child: Center(
                child: SvgIcon(
                  AppIcons.bookmark,
                  // 가게 상세 하단의 큰 버튼은 시안처럼 아이콘도 크게
                  size: size > AppSize.touchTarget ? 24 : 22,
                  filled: saved,
                  color: !loaded
                      ? AppColors.iconMuted
                      : saved
                      ? AppColors.textPrimary
                      : AppColors.textMuted,
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

// 새 토스트가 앞 토스트를 바꾼다
// 버튼이 있는 토스트는 기본으로 사라지지 않아서, 다른 토스트처럼 잠시 뒤 사라지게 한다
void _toast(
  ScaffoldMessengerState messenger,
  String message, [
  SnackBarAction? action,
]) {
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(content: Text(message), action: action, persist: false),
    );
}
