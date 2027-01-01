import 'package:flutter/foundation.dart';

import '../../../data/repositories/group_repository.dart';
import '../../core/view_model.dart';
import 'invitee_picker.dart';

// 이미 있는 그룹에 그룹원을 초대한다
class GroupInviteViewModel extends ViewModel {
  new({required this._groupRepository, required this._groupId});

  final GroupRepository _groupRepository;
  final int _groupId;

  // 그룹을 알려 줘서, 이미 그룹원이거나 초대한 회원은 고를 수 없게 한다
  late final picker = InviteePicker(
    groupRepository: _groupRepository,
    groupId: _groupId,
  )..addListener(notifyListeners);

  @override
  void dispose() {
    picker.dispose();
    super.dispose();
  }

  bool get canInvite => picker.selected.isNotEmpty && picker.agreed;

  bool _submitting = false;

  bool get submitting => _submitting;

  String? _error;

  String? get error => _error;

  // 실패하면 false
  Future<bool> invite() async {
    // 버튼이 막히기 전에 한 번 더 눌러도 한 번만 보낸다
    if (_submitting || !canInvite) return false;

    _submitting = true;
    _error = null;
    notifyListeners();

    var succeeded = true;
    try {
      await _groupRepository.invite(_groupId, [
        for (final user in picker.selected) user.id,
      ]);
    } catch (error) {
      debugPrint('그룹원 초대 실패: $error');
      _error = '초대하지 못했어요. 다시 해 주세요';
      succeeded = false;
    }

    _submitting = false;
    notifyListeners();
    return succeeded;
  }
}
