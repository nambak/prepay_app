<?php

use App\Models\Group;
use App\Models\User;
use Laravel\Sanctum\Sanctum;

beforeEach(function () {
    $this->hana = User::factory()->create(['name' => '김하나', 'phone' => '01012345678']);
    $this->seojun = User::factory()->create(['name' => '박서준', 'phone' => '01011112222']);
    $this->doyun = User::factory()->create(['name' => '이도윤', 'phone' => '01033334444']);

    $this->team = ['name' => '우리 팀', 'color' => 'lavender', 'relation' => 'team'];

    Sanctum::actingAs($this->hana);
});

it('그룹을 만들면 만든 사람이 그룹장이고 초대한 회원은 초대 중이다', function () {
    $made = $this->postJson('/api/groups', [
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
    $this->postJson('/api/groups', $this->team)
        ->assertCreated();
    $this->postJson('/api/groups', [...$this->team, 'invitee_ids' => []])
        ->assertCreated();

    expect(Group::count())->toBe(2);
});

it('관계를 직접 입력하면 그 이름을 저장하고, 아니면 저장하지 않는다', function () {
    $this->postJson('/api/groups', [...$this->team, 'relation' => 'custom', 'relation_label' => '조기축구'])
        ->assertCreated()
        ->assertJsonPath('relation', 'custom')
        ->assertJsonPath('relation_label', '조기축구');

    $this->postJson('/api/groups', [...$this->team, 'relation_label' => '조기축구'])
        ->assertCreated()
        ->assertJsonPath('relation_label', null);

    $this->postJson('/api/groups', [...$this->team, 'relation' => 'custom'])
        ->assertJsonValidationErrors(['relation_label']);
    $this->postJson('/api/groups', [
        ...$this->team,
        'relation' => 'custom',
        'relation_label' => str_repeat('가', 11),
    ])
        ->assertJsonValidationErrors(['relation_label']);
});

it('이름은 1~20자, 색과 관계는 정해진 값만 받는다', function () {
    $this->postJson('/api/groups', [...$this->team, 'name' => str_repeat('가', 20)])
        ->assertCreated();
    $this->postJson('/api/groups', [...$this->team, 'name' => str_repeat('가', 21)])
        ->assertJsonValidationErrors(['name']);
    $this->postJson('/api/groups', [...$this->team, 'name' => '  '])
        ->assertJsonValidationErrors(['name']);
    $this->postJson('/api/groups', [...$this->team, 'color' => 'red'])
        ->assertJsonValidationErrors(['color']);
    $this->postJson('/api/groups', [...$this->team, 'relation' => 'enemy'])
        ->assertJsonValidationErrors(['relation']);
});

it('초대 대상이 하나라도 잘못되면 아무것도 만들지 않는다', function (Closure $wrongId) {
    $this->postJson('/api/groups', [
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

    $this->getJson('/api/groups')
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
