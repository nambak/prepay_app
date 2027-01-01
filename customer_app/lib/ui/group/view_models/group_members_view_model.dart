import '../../../data/repositories/group_repository.dart';
import '../../../domain/models/group.dart';
import '../../core/load_view_model.dart';

// 그룹원 목록. 그룹원 다음에 초대 중인 회원이 온다
class GroupMembersViewModel extends LoadViewModel<List<GroupMember>> {
  new({required this._groupRepository, required this.groupId});

  final GroupRepository _groupRepository;
  final int groupId;

  List<GroupMember>? get members => data;

  // 그룹장을 포함한 그룹원 수. 초대 중인 회원은 세지 않는다
  int get joinedCount => (data ?? []).where((member) => member.joined).length;

  // 그룹장만 초대할 수 있다
  bool get canInvite =>
      (data ?? []).any((member) => member.isMe && member.isOwner);

  @override
  Future<List<GroupMember>> fetch() => _groupRepository.getMembers(groupId);
}
