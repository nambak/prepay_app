<?php

use App\Models\Group;
use App\Models\User;
use Laravel\Sanctum\Sanctum;

beforeEach(function () {
    $this->hana = User::factory()->create(['name' => '김하나', 'phone' => '01012345678']);
    $this->seojun = User::factory()->create(['name' => '박서준', 'phone' => '01011112222']);
    $this->doyun = User::factory()->create(['name' => '이도윤', 'phone' => '01033334444']);
    $this->team = ['name' => '우리 팀', 'color' => 'lavender', 'relation' => 'team'];
    $this->uri = '/api/groups';

    Sanctum::actingAs($this->hana);
});

it('그룹을 만들면 만든 사람이 그룹장이고 초대한 회원은 초대 중이다', function () {
    $made = $this->postJson($this->uri, [
        ...$this->team,
        'invitee_ids' => [$this->seojun->id, $this->doyun->id],
    ])->assertCreated();
    $id = $made->json('id');
    $made->assertExactJson([
        'id' => $id,
        'name' => '우리 팀',
        'color' => 'lavender',
        'relation' => 'team',
        'relation_label' => null,
        'is_owner' => true,
        'member_count' => 1,
        'member_names' => ['김하나'],
    ]);

    $group = Group::findOrFail($id);
    expect($group->owner->is($this->hana))->toBeTrue()
        ->and($group->members()->pluck('users.id')->all())
        ->toBe([$this->hana->id])
        ->and($group->invitees()->pluck('users.id')->all())
        ->toBe([$this->seojun->id, $this->doyun->id]);
});

it('초대 없이도 그룹을 만들 수 있고 이름이 같아도 된다', function () {
    $this->postJson($this->uri, $this->team)
        ->assertCreated();
    $this->postJson($this->uri, [...$this->team, 'invitee_ids' => []])
        ->assertCreated();

    expect(Group::count())->toBe(2);
});

it('관계를 직접 입력하면 그 이름을 저장하고, 아니면 저장하지 않는다', function () {
    $this->postJson($this->uri, [...$this->team, 'relation' => 'custom', 'relation_label' => '조기축구'])
        ->assertCreated()
        ->assertJsonPath('relation', 'custom')
        ->assertJsonPath('relation_label', '조기축구');

    $this->postJson($this->uri, [...$this->team, 'relation_label' => '조기축구'])
        ->assertCreated()
        ->assertJsonPath('relation_label', null);

    $this->postJson($this->uri, [...$this->team, 'relation' => 'custom'])
        ->assertJsonValidationErrors(['relation_label']);
    $this->postJson($this->uri, [
        ...$this->team,
        'relation' => 'custom',
        'relation_label' => str_repeat('가', 11),
    ])
        ->assertJsonValidationErrors(['relation_label']);
});

it('이름은 1~20자, 색과 관계는 정해진 값만 받는다', function () {
    $this->postJson($this->uri, [...$this->team, 'name' => str_repeat('가', 20)])
        ->assertCreated();
    $this->postJson($this->uri, [...$this->team, 'name' => str_repeat('가', 21)])
        ->assertJsonValidationErrors(['name']);
    $this->postJson($this->uri, [...$this->team, 'name' => '  '])
        ->assertJsonValidationErrors(['name']);
    $this->postJson($this->uri, [...$this->team, 'color' => 'red'])
        ->assertJsonValidationErrors(['color']);
    $this->postJson($this->uri, [...$this->team, 'relation' => 'enemy'])
        ->assertJsonValidationErrors(['relation']);
});

it('초대 대상이 하나라도 잘못되면 아무것도 만들지 않는다', function (Closure $wrongId) {
    $this->postJson($this->uri, [
        ...$this->team,
        'invitee_ids' => [$this->seojun->id, $wrongId($this)],
    ])
        ->assertJsonValidationErrors(['invitee_ids.1']);

    expect(Group::count())->toBe(0);
})->with([
    '없는 회원' => [fn () => 0],
    '탈퇴한 회원' => [fn ($test) => tap($test->doyun)->withdraw()->id],
    '나 자신' => [fn ($test) => $test->hana->id],
    '같은 회원을 두 번' => [fn ($test) => $test->seojun->id],
    '숫자가 아님' => [fn () => 'abc'],
]);

it('내 그룹과 초대받은 그룹을 나눠서 준다', function () {
    $old = $this->hana->createGroup($this->team, [$this->seojun->id]);
    $new = $this->hana->createGroup(['name' => '우리 가족', 'color' => 'peach', 'relation' => 'family']);
    $hiking = $this->seojun->createGroup([
        'name' => '주말 등산',
        'color' => 'mint',
        'relation' => 'custom',
        'relation_label' => '등산',
    ], [$this->hana->id]);
    // 남의 그룹은 나오지 않는다
    $this->doyun->createGroup($this->team);

    $this->getJson($this->uri)
        ->assertOk()
        ->assertExactJson([
            'invited' => [[
                'id' => $hiking->id,
                'name' => '주말 등산',
                'color' => 'mint',
                'relation' => 'custom',
                'relation_label' => '등산',
                'inviter_name' => '박서준',
            ]],
            // 최근에 만든 그룹이 위
            'groups' => [
                [
                    'id' => $new->id,
                    'name' => '우리 가족',
                    'color' => 'peach',
                    'relation' => 'family',
                    'relation_label' => null,
                    'is_owner' => true,
                    'member_count' => 1,
                    'member_names' => ['김하나'],
                ],
                [
                    'id' => $old->id,
                    'name' => '우리 팀',
                    'color' => 'lavender',
                    'relation' => 'team',
                    'relation_label' => null,
                    'is_owner' => true,
                    'member_count' => 1,
                    'member_names' => ['김하나'],
                ],
            ],
        ]);
});

it('초대를 수락하면 그룹원이 되고, 그룹원 이름은 그룹장부터 들어온 순서로 4명까지 준다', function () {
    $group = $this->seojun->createGroup($this->team, [$this->hana->id, $this->doyun->id]);
    $others = User::factory()->count(3)->create();
    $group->invite($others->modelKeys());

    $this->travel(1)->minutes();
    Sanctum::actingAs($this->doyun);
    $this->putJson($this->uri."/{$group->id}/invitation")->assertNoContent();

    $this->travel(1)->minutes();
    Sanctum::actingAs($this->hana);
    $this->putJson($this->uri."/{$group->id}/invitation")->assertNoContent();

    foreach ($others as $other) {
        $this->travel(1)->minutes();
        Sanctum::actingAs($other);
        $this->putJson($this->uri."/{$group->id}/invitation")->assertNoContent();
    }

    Sanctum::actingAs($this->hana);
    $this->getJson($this->uri)
        ->assertJsonPath('invited', [])
        ->assertJsonPath('groups.0.is_owner', false)
        ->assertJsonPath('groups.0.member_count', 6)
        ->assertJsonPath('groups.0.member_names', ['박서준', '이도윤', '김하나', $others[0]->name]);

    // 이미 그룹원이면 수락도 거절도 할 수 없다. 거절로 그룹에서 나가지 못한다
    $this->putJson($this->uri."/{$group->id}/invitation")->assertNotFound();
    $this->deleteJson($this->uri."/{$group->id}/invitation")->assertNotFound();
    expect($group->members()->count())->toBe(6);
});

it('초대를 거절하면 초대가 지워진다', function () {
    $group = $this->seojun->createGroup($this->team, [$this->hana->id]);

    $this->deleteJson($this->uri."/{$group->id}/invitation")->assertNoContent();
    $this->getJson($this->uri)->assertExactJson(['invited' => [], 'groups' => []]);
    expect($group->users()->count())->toBe(1);

    // 초대가 없으면 수락도 거절도 404
    $this->putJson($this->uri."/{$group->id}/invitation")->assertNotFound();
    $this->deleteJson($this->uri."/{$group->id}/invitation")->assertNotFound();
    $this->putJson($this->uri.'/0/invitation')->assertNotFound();
});

it('그룹 상세는 그룹원만 본다', function () {
    $group = $this->seojun->createGroup($this->team, [$this->hana->id]);

    // 초대 중이면 아직 볼 수 없다
    $this->getJson($this->uri."/{$group->id}")->assertForbidden();
    $this->getJson($this->uri."/{$group->id}/members")->assertForbidden();
    $this->getJson($this->uri.'/0')->assertNotFound();
    $this->getJson($this->uri.'/abc')->assertNotFound();

    $this->putJson($this->uri."/{$group->id}/invitation")->assertNoContent();
    $this->getJson($this->uri."/{$group->id}")
        ->assertOk()
        ->assertExactJson([
            'id' => $group->id,
            'name' => '우리 팀',
            'color' => 'lavender',
            'relation' => 'team',
            'relation_label' => null,
            'is_owner' => false,
            'member_count' => 2,
            'member_names' => ['박서준', '김하나'],
        ]);
});

it('그룹원 목록은 그룹원의 번호를 그대로, 초대 중인 회원은 가려서 준다', function () {
    $group = $this->hana->createGroup($this->team, [$this->seojun->id, $this->doyun->id]);
    $this->travel(1)->minutes();
    $group->accept($this->doyun);
    $noPhone = User::factory()->create(['name' => '최하은']);
    $group->invite([$noPhone->id]);

    $this->getJson($this->uri."/{$group->id}/members")
        ->assertOk()
        ->assertExactJson(['members' => [
            [
                'id' => $this->hana->id,
                'name' => '김하나',
                'phone' => '010-1234-5678',
                'is_owner' => true,
                'is_me' => true,
                'joined' => true,
            ],
            [
                'id' => $this->doyun->id,
                'name' => '이도윤',
                'phone' => '010-3333-4444',
                'is_owner' => false,
                'is_me' => false,
                'joined' => true,
            ],
            [
                'id' => $this->seojun->id,
                'name' => '박*준',
                'phone' => '010-****-2222',
                'is_owner' => false,
                'is_me' => false,
                'joined' => false,
            ],
            [
                'id' => $noPhone->id,
                'name' => '최*은',
                'phone' => null,
                'is_owner' => false,
                'is_me' => false,
                'joined' => false,
            ],
        ]]);
});

it('그룹장만 초대하고, 이미 그룹원이거나 초대 중인 회원은 다시 초대할 수 없다', function () {
    $group = $this->hana->createGroup($this->team, [$this->seojun->id]);
    $group->accept($this->seojun);

    $this->postJson($this->uri."/{$group->id}/invitations", ['invitee_ids' => [$this->doyun->id]])
        ->assertNoContent();
    expect($group->invitees()->pluck('users.id')->all())->toBe([$this->doyun->id]);

    foreach ([[$this->doyun->id], [$this->seojun->id], [$this->hana->id], []] as $ids) {
        $this->postJson($this->uri."/{$group->id}/invitations", ['invitee_ids' => $ids])
            ->assertUnprocessable();
    }
    $newUser = User::factory()->create();
    $this->postJson($this->uri."/{$group->id}/invitations", ['invitee_ids' => [$newUser->id, $this->doyun->id]])
        ->assertJsonValidationErrors(['invitee_ids.1']);
    expect($group->invitees()->count())->toBe(1);

    // 그룹원은 초대할 수 없다
    Sanctum::actingAs($this->seojun);
    $this->postJson($this->uri."/{$group->id}/invitations", ['invitee_ids' => [$newUser->id]])
        ->assertForbidden();
});

it('회원을 찾을 때 그룹을 알려 주면 이미 그룹원이거나 초대 중인지 표시한다', function () {
    $group = $this->hana->createGroup($this->team, [$this->seojun->id]);

    $uri = '/api/users/search';
    $this->postJson($uri, ['phone' => '01011112222', 'group_id' => $group->id])
        ->assertJsonPath('users.0.invitable', false);
    $this->postJson($uri, ['phone' => '01033334444', 'group_id' => $group->id])
        ->assertJsonPath('users.0.invitable', true);

    // 내가 그룹장이 아닌 그룹은 물어볼 수 없다
    $theirs = $this->seojun->createGroup($this->team, [$this->hana->id]);
    $this->postJson($uri, ['phone' => '01033334444', 'group_id' => $theirs->id])
        ->assertJsonValidationErrors(['group_id']);
});

it('탈퇴하면 그룹원·초대에서 빠지고, 그룹장이던 그룹은 지워진다', function () {
    $mine = $this->hana->createGroup($this->team, [$this->seojun->id]);
    $joined = $this->seojun->createGroup($this->team, [$this->hana->id, $this->doyun->id]);
    $joined->accept($this->hana);
    $invited = $this->doyun->createGroup($this->team, [$this->hana->id]);

    $this->hana->withdraw();

    expect(Group::find($mine->id))->toBeNull()
        ->and($joined->users()->pluck('users.id')->all())
        ->toBe([$this->seojun->id, $this->doyun->id])
        ->and($invited->users()->pluck('users.id')->all())
        ->toBe([$this->doyun->id]);
});
