import 'dart:ui';

import '../../domain/models/group.dart';
import '../core/tokens.dart';

// 그룹 색과 관계를 화면에 보여 주는 값
extension GroupColorLook on GroupColor {
  Color get color => switch (this) {
    GroupColor.lavender => AppColors.groupLavender,
    GroupColor.peach => AppColors.groupPeach,
    GroupColor.mint => AppColors.groupMint,
    GroupColor.sky => AppColors.groupSky,
    GroupColor.butter => AppColors.groupButter,
    GroupColor.gray => AppColors.toggleOff,
  };

  // 색을 고를 때 읽어 주는 이름
  String get label => switch (this) {
    GroupColor.lavender => '라벤더',
    GroupColor.peach => '피치',
    GroupColor.mint => '민트',
    GroupColor.sky => '스카이',
    GroupColor.butter => '버터',
    GroupColor.gray => '그레이',
  };
}

extension GroupRelationLabel on GroupRelation {
  String get label => switch (this) {
    GroupRelation.family => '가족',
    GroupRelation.couple => '연인',
    GroupRelation.friend => '친구',
    GroupRelation.team => '회사/팀',
    GroupRelation.school => '학교/동아리',
    GroupRelation.club => '동호회',
    GroupRelation.social => '친목',
    GroupRelation.custom => '직접 입력',
  };
}

// 직접 입력한 관계는 입력한 이름으로 보여 준다
String relationName(GroupRelation relation, String? relationLabel) =>
    relation == GroupRelation.custom && relationLabel != null
    ? relationLabel
    : relation.label;

// ex: "김하나 외 6명". 혼자면 이름만
String membersSummary(Group group) => group.memberCount > 1
    ? '${group.memberNames.first} 외 ${group.memberCount - 1}명'
    : group.memberNames.first;
