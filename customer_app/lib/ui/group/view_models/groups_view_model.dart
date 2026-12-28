import 'package:flutter/foundation.dart';

import '../../../data/repositories/group_repository.dart';
import '../../../domain/models/group.dart';
import '../../core/load_view_model.dart';

// 그룹 목록. 초대받은 그룹과 내 그룹을 불러오고, 초대를 수락하거나 거절한다
class GroupsViewModel extends LoadViewModel<Groups> {
  new({required this._groupRepository});

  final GroupRepository _groupRepository;

  Groups? get groups => data;

  // 수락이나 거절을 보내고 있는 그룹
  final _answering = <int>{};

  bool isAnswering(int groupId) => _answering.contains(groupId);

  @override
  Future<Groups> fetch() => _groupRepository.getGroups();

  // 실패하면 false
  Future<bool> accept(GroupInvitation invitation) =>
      _answer(invitation.id, _groupRepository.accept);

  Future<bool> decline(GroupInvitation invitation) =>
      _answer(invitation.id, _groupRepository.decline);

  Future<bool> _answer(int groupId, Future<void> Function(int) send) async {
    // 버튼이 막히기 전에 한 번 더 눌러도 한 번만 보낸다
    if (!_answering.add(groupId)) return true;
    notifyListeners();

    var succeeded = true;
    try {
      await send(groupId);
    } catch (error) {
      debugPrint('초대 응답 실패: $error');
      succeeded = false;
    }

    // 실패했어도 다시 불러온다. 그사이 그룹장이 그룹을 지워 초대가 사라졌을 수 있다
    await load();
    _answering.remove(groupId);
    notifyListeners();
    return succeeded;
  }
}
