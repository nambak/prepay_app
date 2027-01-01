import 'package:flutter/foundation.dart';

import 'view_model.dart';

// 화면을 열 때 서버에서 데이터를 불러와서 보여 주는 view model.
// 불러오기 전과 불러오는 중에는 data가 null이고, 실패하면 failed가 true가 된다.
abstract class LoadViewModel<T> extends ViewModel {
  T? _data;

  T? get data => _data;

  bool _failed = false;

  bool get failed => _failed;

  bool get loading => _data == null && !_failed;

  // 무엇을 불러올지. 화면에서는 부르지 말고 load()를 부른다.
  @protected
  Future<T> fetch();

  // 가장 나중에 부른 load()의 번호
  int _latest = 0;

  // clear면 불러오기 전에 이전 데이터를 비운다. 기간을 바꿀 때 이전 목록이 남아 보이지 않게 한다
  Future<void> load({bool clear = false}) async {
    final request = ++_latest;
    if (clear) _data = null;

    _failed = false;
    notifyListeners();

    try {
      final data = await fetch();
      // 그사이 다시 불렀으면 늦게 온 응답은 버린다. 옛 데이터가 새 데이터를 덮지 않게 한다
      if (request != _latest) return;
      _data = data;
    } catch (error) {
      debugPrint('$runtimeType 불러오기 실패: $error');
      if (request != _latest) return;
      _failed = true;
    }
    notifyListeners();
  }
}
