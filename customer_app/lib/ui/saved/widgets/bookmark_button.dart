import 'package:material_ui/material_ui.dart';

import '../../../data/repositories/saved_repository.dart';
import '../../../domain/models/store.dart';
import '../../core/icons.dart';
import '../../core/tokens.dart';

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

    // 저장 상태를 받기 전이거나 받지 못했으면 다시 받아 보기만 한다
    if (!savedRepository.loaded) {
      if (!await savedRepository.ensureLoaded()) {
        _toast(messenger, '저장한 가게를 불러오지 못했어요. 다시 해 주세요.');
      }
      return;
    }

    final before = savedRepository.listIdsOf(store.id);
    if (before.isEmpty) {
      _toast(messenger, '기본 리스트에 저장했어요');
      // 받은 뒤에는 서버가 만들어 둔 기본 리스트가 늘 있다
      await _setLists(messenger, {savedRepository.defaultList!.id});
    } else {
      _toast(
        messenger,
        '저장을 취소했어요',
        SnackBarAction(
          label: '되돌리기',
          onPressed: () => _setLists(messenger, before),
        ),
      );
      await _setLists(messenger, {});
    }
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
