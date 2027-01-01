import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:prepay_app/ui/core/load_view_model.dart';

// 부를 때마다 응답을 기다리게 두고, 테스트가 순서를 정해 끝낸다
class _Numbers extends LoadViewModel<int> {
  final pending = <Completer<int>>[];

  @override
  Future<int> fetch() {
    pending.add(Completer());
    return pending.last.future;
  }
}

void main() {
  test('늦게 온 앞선 응답은 나중 응답을 덮어쓰지 않는다', () async {
    final viewModel = _Numbers();
    final first = viewModel.load();
    final second = viewModel.load();

    viewModel.pending[1].complete(2);
    await second;
    viewModel.pending[0].complete(1);
    await first;

    expect(viewModel.data, 2);
  });

  test('늦게 온 앞선 실패는 나중 응답을 실패로 바꾸지 않는다', () async {
    final viewModel = _Numbers();
    final first = viewModel.load();
    final second = viewModel.load();

    viewModel.pending[1].complete(2);
    await second;
    viewModel.pending[0].completeError(StateError('끊김'));
    await first;

    expect(viewModel.data, 2);
    expect(viewModel.failed, isFalse);
  });
}
