import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:prepay_app/data/repositories/group_repository.dart';
import 'package:prepay_app/data/services/api_client.dart';
import 'package:prepay_app/domain/models/group.dart';

import 'saved_fixtures.dart';

// 서버 GroupResource와 같은 모양의 응답
const _team = {
  'id': 1,
  'name': '우리 팀',
  'color': 'lavender',
  'relation': 'team',
  'relation_label': null,
  'is_owner': true,
  'member_count': 2,
  'member_names': ['Test User', '박서준'],
};

// 받은 요청은 sent에 쌓고, 응답은 respond가 정한다
GroupRepository _repository(
  List<http.Request> sent,
  http.Response Function(http.Request request) respond,
) => GroupRepository(
  apiClient: mockApiClient((request) async {
    sent.add(request);
    return respond(request);
  }),
);

JsonMap _body(http.Request request) => jsonDecode(request.body) as JsonMap;

void main() {
  test('내 그룹과 초대받은 그룹을 앱 모델로 바꾼다', () async {
    final sent = <http.Request>[];
    final repository = _repository(
      sent,
      (_) => jsonResponse({
        'invited': [
          {
            'id': 2,
            'name': '주말 등산',
            'color': 'mint',
            'relation': 'custom',
            'relation_label': '등산',
            'inviter_name': '박서준',
          },
        ],
        'groups': [
          _team,
          // 앱이 모르는 색과 관계가 와도 죽지 않는다
          {..._team, 'id': 3, 'color': 'neon', 'relation': 'neighbor'},
        ],
      }),
    );

    final groups = await repository.getGroups();

    expect(sent.single.url.path, '/api/groups');

    final invitation = groups.invited.single;
    expect(invitation.id, 2);
    expect(invitation.name, '주말 등산');
    expect(invitation.color, GroupColor.mint);
    expect(invitation.relation, GroupRelation.custom);
    expect(invitation.relationLabel, '등산');
    expect(invitation.inviterName, '박서준');

    final team = groups.groups.first;
    expect(team.id, 1);
    expect(team.name, '우리 팀');
    expect(team.color, GroupColor.lavender);
    expect(team.relation, GroupRelation.team);
    expect(team.relationLabel, isNull);
    expect(team.isOwner, isTrue);
    expect(team.memberCount, 2);
    expect(team.memberNames, ['Test User', '박서준']);

    expect(groups.groups.last.color, GroupColor.gray);
    expect(groups.groups.last.relation, GroupRelation.custom);
  });

  test('그룹을 만들 때 직접 입력한 관계 이름과 초대할 회원 번호를 보낸다', () async {
    final sent = <http.Request>[];
    final repository = _repository(sent, (_) => jsonResponse(_team, 201));

    final group = await repository.createGroup(
      GroupDraft(
        name: '조기축구',
        color: GroupColor.sky,
        relation: GroupRelation.custom,
        relationLabel: '축구',
        inviteeIds: [2, 3],
      ),
    );

    // 직접 입력이 아니면 관계 이름을 보내지 않는다
    await repository.createGroup(
      GroupDraft(
        name: '우리 팀',
        color: GroupColor.lavender,
        relation: GroupRelation.team,
        relationLabel: '축구',
        inviteeIds: [],
      ),
    );

    expect(group.id, 1);
    expect(sent.first.method, 'POST');
    expect(sent.first.url.path, '/api/groups');
    expect(_body(sent.first), {
      'name': '조기축구',
      'color': 'sky',
      'relation': 'custom',
      'relation_label': '축구',
      'invitee_ids': [2, 3],
    });
    expect(_body(sent.last), {
      'name': '우리 팀',
      'color': 'lavender',
      'relation': 'team',
      'invitee_ids': <int>[],
    });
  });

  test('그룹 하나와 그룹원 목록을 불러온다', () async {
    final sent = <http.Request>[];
    final repository = _repository(
      sent,
      (request) => request.url.path.endsWith('/members')
          ? jsonResponse({
              'members': [
                {
                  'id': 1,
                  'name': 'Test User',
                  'phone': '010-1234-5678',
                  'is_owner': true,
                  'is_me': true,
                  'joined': true,
                },
                {
                  'id': 4,
                  'name': '최*은',
                  'phone': null,
                  'is_owner': false,
                  'is_me': false,
                  'joined': false,
                },
              ],
            })
          : jsonResponse(_team),
    );

    expect((await repository.getGroup(1)).name, '우리 팀');
    final members = await repository.getMembers(1);

    expect(sent.map((request) => request.url.path), [
      '/api/groups/1',
      '/api/groups/1/members',
    ]);
    expect(
      members.map(
        (member) => (
          member.id,
          member.name,
          member.phone,
          member.isOwner,
          member.isMe,
          member.joined,
        ),
      ),
      [
        (1, 'Test User', '010-1234-5678', true, true, true),
        // 번호가 없는 회원
        (4, '최*은', null, false, false, false),
      ],
    );
  });

  test('회원 찾기는 번호를 주소가 아니라 본문으로 보낸다', () async {
    final sent = <http.Request>[];
    final repository = _repository(
      sent,
      (request) => jsonResponse({
        'users': [
          {
            'id': 2,
            'name': '박*준',
            'phone': '010-****-2222',
            // 그룹을 알려 줄 때만 온다
            if (_body(request).containsKey('group_id')) 'invitable': false,
          },
        ],
      }),
    );

    final found = await repository.searchUsers(phone: '2222', name: '박서준');
    final inGroup = await repository.searchUsers(
      phone: '01011112222',
      groupId: 1,
    );

    expect(sent.first.method, 'POST');
    expect(sent.first.url.toString(), 'http://test/api/users/search');
    expect(_body(sent.first), {'phone': '2222', 'name': '박서준'});
    expect(_body(sent.last), {'phone': '01011112222', 'group_id': 1});

    expect(found.single.id, 2);
    expect(found.single.name, '박*준');
    expect(found.single.phone, '010-****-2222');
    expect(found.single.invitable, isTrue);
    expect(inGroup.single.invitable, isFalse);
  });

  test('초대는 회원 번호를 보내고, 수락은 PUT, 거절은 DELETE로 보낸다', () async {
    final sent = <http.Request>[];
    final repository = _repository(sent, (_) => http.Response('', 204));

    await repository.invite(1, [2, 3]);
    await repository.accept(5);
    await repository.decline(6);

    expect(sent.map((request) => '${request.method} ${request.url.path}'), [
      'POST /api/groups/1/invitations',
      'PUT /api/groups/5/invitation',
      'DELETE /api/groups/6/invitation',
    ]);
    expect(_body(sent.first), {
      'invitee_ids': [2, 3],
    });
  });
}
