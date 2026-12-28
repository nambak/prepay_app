import 'package:http/http.dart' as http;
import 'package:prepay_app/data/repositories/group_repository.dart';

import 'saved_fixtures.dart';

// 그룹 화면 테스트가 같이 쓰는 응답 조각과 저장소

// 서버 GroupResource와 같은 모양
final teamJson = {
  'id': 1,
  'name': '우리 팀',
  'color': 'lavender',
  'relation': 'team',
  'relation_label': null,
  'is_owner': true,
  'member_count': 2,
  'member_names': ['Test User', '박서준'],
};

// 서버 GroupInvitationResource와 같은 모양
final hikingInvitationJson = {
  'id': 2,
  'name': '주말 등산',
  'color': 'mint',
  'relation': 'club',
  'relation_label': null,
  'inviter_name': '박서준',
};

// 받은 요청은 sent에 쌓고, 응답은 respond가 정한다
GroupRepository buildGroupRepository(
  List<http.Request> sent,
  http.Response Function(http.Request request) respond,
) => GroupRepository(
  apiClient: mockApiClient((request) async {
    sent.add(request);
    return respond(request);
  }),
);
