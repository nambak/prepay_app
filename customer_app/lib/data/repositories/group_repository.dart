import '../../domain/models/group.dart';
import '../services/api_client.dart';

class GroupRepository {
  new({required this._apiClient});

  final ApiClient _apiClient;

  Future<Groups> getGroups() async {
    final json = await _apiClient.getGroups();
    return Groups(
      invited: [
        for (final invitation in json['invited'] as List)
          _invitationFromJson(invitation as JsonMap),
      ],
      groups: [
        for (final group in json['groups'] as List)
          _groupFromJson(group as JsonMap),
      ],
    );
  }

  // 관계 이름은 직접 입력일 때만 보낸다
  Future<Group> createGroup(GroupDraft draft) async => _groupFromJson(
    await _apiClient.createGroup({
      'name': draft.name,
      'color': draft.color.name,
      'relation': draft.relation.name,
      if (draft.relation == GroupRelation.custom)
        'relation_label': draft.relationLabel,
      'invitee_ids': draft.inviteeIds,
    }),
  );

  Future<Group> getGroup(int id) async =>
      _groupFromJson(await _apiClient.getGroup(id));

  // 그룹원 다음에 초대 중인 회원이 온다
  Future<List<GroupMember>> getMembers(int groupId) async {
    final json = await _apiClient.getGroupMembers(groupId);
    return [
      for (final member in json['members'] as List)
        _memberFromJson(member as JsonMap),
    ];
  }

  Future<void> invite(int groupId, List<int> userIds) =>
      _apiClient.inviteToGroup(groupId, userIds);

  Future<void> accept(int groupId) => _apiClient.acceptInvitation(groupId);

  Future<void> decline(int groupId) => _apiClient.declineInvitation(groupId);

  // phone은 전체 번호나 뒤 4자리. 뒤 4자리라면 name도 있어야 한다
  // groupId를 주면 그 그룹에 초대할 수 있는 회원인지도 알려 준다
  Future<List<FoundUser>> searchUsers({
    required String phone,
    String? name,
    int? groupId,
  }) async {
    final json = await _apiClient.searchUsers(
      phone: phone,
      name: name,
      groupId: groupId,
    );
    return [
      for (final user in json['users'] as List)
        _foundUserFromJson(user as JsonMap),
    ];
  }
}

Group _groupFromJson(JsonMap json) => Group(
  id: json['id'] as int,
  name: json['name'] as String,
  color: GroupColor.fromName(json['color']),
  relation: GroupRelation.fromName(json['relation']),
  relationLabel: json['relation_label'] as String?,
  isOwner: json['is_owner'] as bool,
  memberCount: json['member_count'] as int,
  memberNames: (json['member_names'] as List).cast<String>(),
);

GroupInvitation _invitationFromJson(JsonMap json) => GroupInvitation(
  id: json['id'] as int,
  name: json['name'] as String,
  color: GroupColor.fromName(json['color']),
  relation: GroupRelation.fromName(json['relation']),
  relationLabel: json['relation_label'] as String?,
  inviterName: json['inviter_name'] as String,
);

GroupMember _memberFromJson(JsonMap json) => GroupMember(
  id: json['id'] as int,
  name: json['name'] as String,
  phone: json['phone'] as String?,
  isOwner: json['is_owner'] as bool,
  isMe: json['is_me'] as bool,
  joined: json['joined'] as bool,
);

// invitable은 그룹을 알려 줬을 때만 온다
FoundUser _foundUserFromJson(JsonMap json) => FoundUser(
  id: json['id'] as int,
  name: json['name'] as String,
  phone: json['phone'] as String,
  invitable: json['invitable'] as bool? ?? true,
);
