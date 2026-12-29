// 그룹 색. 만들 때 고르는 여섯 가지
enum GroupColor {
  lavender,
  peach,
  mint,
  sky,
  butter,
  gray;

  // 앱이 모르는 색이 오면 그레이로 보여준다
  static GroupColor fromName(Object? name) => values.asNameMap()[name] ?? gray;
}

// 그룹원과의 관계
enum GroupRelation {
  family,
  couple,
  friend,
  team,
  school,
  club,
  social,
  custom; // 직접 입력. 이름은 relationLabel에 있다

  // 앱이 모르는 관계가 오면 직접 입력으로 본다
  static GroupRelation fromName(Object? name) =>
      values.asNameMap()[name] ?? custom;
}

// 내가 그룹원인 그룹
class Group {
  const new({
    required this.id,
    required this.name,
    required this.color,
    required this.relation,
    required this.relationLabel,
    required this.isOwner,
    required this.memberCount,
    required this.memberNames,
  });

  final int id;
  final String name;
  final GroupColor color;
  final GroupRelation relation;
  final String? relationLabel; // 직접 입력한 관계 이름
  final bool isOwner; // 내가 그룹장인지
  final int memberCount; // 그룹장을 포함한 그룹원 수. 초대 중인 회원은 세지 않는다
  final List<String> memberNames; // 그룹장부터 들어온 순서로 앞의 몇 명
  // 이름과 직접 입력한 관계 이름의 글자 수. 서버 Group 모델의 상수와 같은 값
  static const nameLength = 20;
  static const relationLabelLength = 10;
}

// 초대받고 아직 수락하지 않은 그룹
class GroupInvitation {
  const new({
    required this.id,
    required this.name,
    required this.color,
    required this.relation,
    required this.relationLabel,
    required this.inviterName,
  });

  final int id; // 그룹 id
  final String name;
  final GroupColor color;
  final GroupRelation relation;
  final String? relationLabel;
  final String inviterName; // 그룹장 이름
}

// 그룹 목록 화면에 보여 줄 것
class Groups {
  const new({required this.invited, required this.groups});

  final List<GroupInvitation> invited;
  final List<Group> groups;
}

// 그룹원이거나 초대 중인 회원. 초대 중이면 서버가 이름과 번호를 가려서 준다
class GroupMember {
  const new({
    required this.id,
    required this.name,
    required this.phone,
    required this.isOwner,
    required this.isMe,
    required this.joined,
  });

  final int id;
  final String name;
  final String? phone; // 번호가 없는 회원은 null
  final bool isOwner;
  final bool isMe;
  final bool joined; // 초대 중이면 false
}

// 전화번호로 찾은 회원. 서버가 이름과 번호를 가려서 준다
class FoundUser {
  const new({
    required this.id,
    required this.name,
    required this.phone,
    required this.invitable,
  });

  final int id;
  final String name;
  final String phone;
  final bool invitable; // 이미 그룹원이거나 초대 중이면 false
}

// 새로 만들 그룹
class GroupDraft {
  const new({
    required this.name,
    required this.color,
    required this.relation,
    required this.relationLabel,
    required this.inviteeIds,
  });

  final String name;
  final GroupColor color;
  final GroupRelation relation;
  final String? relationLabel;
  final List<int> inviteeIds;
}
