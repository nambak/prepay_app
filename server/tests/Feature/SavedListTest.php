<?php

use App\Models\Store;
use App\Models\User;
use Laravel\Sanctum\Sanctum;

beforeEach(function () {
    $this->user = User::factory()->create();
    $this->cafe = Store::factory()->create(['name' => '하루카페 강남점', 'kind' => 'cafe']);
    $this->flower = Store::factory()->create(['name' => '봄꽃집', 'kind' => 'shop']);

    Sanctum::actingAs($this->user);
});

it('리스트를 만들고 이름을 바꾼다', function () {
    $made = $this->postJson('/api/saved-lists', ['name' => '강남 맛집'])->assertCreated();
    $id = $made->json('id');
    $made->assertExactJson(['id' => $id, 'name' => '강남 맛집', 'is_default' => false, 'store_count' => 0]);

    $this->user->saveStore($this->cafe, [$id]);
    $this->patchJson("/api/saved-lists/{$id}", ['name' => '송파 맛집'])
        ->assertOk()
        ->assertExactJson(['id' => $id, 'name' => '송파 맛집', 'is_default' => false, 'store_count' => 1]);

    // 기본 리스트도 이름은 바꿀 수 있다
    $default = $this->user->defaultSavedList();
    $this->patchJson("/api/saved-lists/{$default->id}", ['name' => '자주 가는 곳'])
        ->assertOk()
        ->assertJsonPath('name', '자주 가는 곳')
        ->assertJsonPath('is_default', true);
});

it('이름은 앞뒤 공백을 빼고 1~15자, 같은 이름은 막는다', function () {
    $id = $this->postJson('/api/saved-lists', ['name' => ' 강남 맛집 '])
        ->assertCreated()
        ->assertJsonPath('name', '강남 맛집')
        ->json('id');

    $this->postJson('/api/saved-lists', ['name' => ' 강남 맛집'])
        ->assertJsonValidationErrors(['name' => '같은 이름의 리스트가 있어요.']);
    $this->postJson('/api/saved-lists', ['name' => str_repeat('가', 16)])
        ->assertJsonValidationErrors(['name' => '리스트 이름 항목은 15자까지 입력할 수 있어요.']);
    foreach (['', '   '] as $blank) {
        $this->postJson('/api/saved-lists', ['name' => $blank])
            ->assertJsonValidationErrors(['name' => '리스트 이름 항목을 입력해 주세요.']);
    }
    $this->postJson('/api/saved-lists', ['name' => str_repeat('가', 15)])->assertCreated();

    // 이름 바꾸기에서 자기 이름 그대로는 된다
    $this->patchJson("/api/saved-lists/{$id}", ['name' => '강남 맛집'])->assertOk();

    // 다른 회원은 같은 이름을 쓸 수 있다
    Sanctum::actingAs(User::factory()->create());
    $this->postJson('/api/saved-lists', ['name' => '강남 맛집'])->assertCreated();
});

it('글자 수는 이모지도 보이는 글자 하나로 센다', function () {
    // 이모지는 코드포인트 2개지만 앱 카운터처럼 1자
    $this->postJson('/api/saved-lists', ['name' => str_repeat('👍🏻', 15)])->assertCreated();
    $this->postJson('/api/saved-lists', ['name' => str_repeat('👍🏻', 16)])
        ->assertJsonValidationErrors(['name' => '리스트 이름 항목은 15자까지 입력할 수 있어요.']);
    // 기호를 끝없이 붙인 한 글자는 칸 크기에서 막는다
    $this->postJson('/api/saved-lists', ['name' => 'a'.str_repeat("\u{0301}", 255)])
        ->assertJsonValidationErrors(['name' => '리스트 이름 항목은 255자까지 입력할 수 있어요.']);
});

it('리스트는 기본 리스트를 포함해 20개까지 만든다', function () {
    foreach (range(1, 19) as $n) {
        $this->postJson('/api/saved-lists', ['name' => "리스트 {$n}"])->assertCreated();
    }

    $this->postJson('/api/saved-lists', ['name' => '하나 더'])
        ->assertJsonValidationErrors(['name' => '리스트는 20개까지 만들 수 있어요.']);
    expect($this->user->savedLists()->count())->toBe(20);
});

it('리스트를 지우면 그 리스트에만 있던 가게는 담은 시각 그대로 기본 리스트로 옮긴다', function () {
    $default = $this->user->defaultSavedList();
    $gangnam = $this->user->savedLists()->create(['name' => '강남 맛집']);
    $songpa = $this->user->savedLists()->create(['name' => '송파 맛집']);

    // 다른 회원이 담은 줄은 '다른 리스트'로 치지 않는다
    $other = User::factory()->create();
    $other->saveStore($this->cafe, [$other->defaultSavedList()->id]);

    $this->travelTo('2026-11-30 10:00:00');
    $this->user->saveStore($this->cafe, [$gangnam->id]);
    $this->travelTo('2026-11-30 11:00:00');
    $this->user->saveStore($this->flower, [$gangnam->id, $songpa->id]);

    $this->travelTo('2026-11-30 13:00:00');
    $this->deleteJson("/api/saved-lists/{$gangnam->id}")->assertNoContent();

    $this->getJson('/api/saved')
        ->assertJsonPath('lists.*.id', [$default->id, $songpa->id])
        ->assertJsonPath('lists.*.store_count', [1, 1])
        ->assertJsonPath('stores.*.name', ['봄꽃집', '하루카페 강남점'])
        ->assertJsonPath('stores.*.list_ids', [[$songpa->id], [$default->id]])
        ->assertJsonPath('stores.*.saved_at', ['2026-11-30T11:00:00+09:00', '2026-11-30T10:00:00+09:00']);
});

it('기본 리스트는 지울 수 없다', function () {
    $default = $this->user->defaultSavedList();

    $this->deleteJson("/api/saved-lists/{$default->id}")
        ->assertJsonValidationErrors(['list' => '기본 리스트는 지울 수 없어요.']);
    $this->assertModelExists($default);
});

it('남의 리스트는 바꾸거나 지울 수 없다', function () {
    $others = User::factory()->create()->savedLists()->create(['name' => '강남 맛집']);

    $this->patchJson("/api/saved-lists/{$others->id}", ['name' => '내 것'])->assertNotFound();
    // 이름이 규칙에 맞지 않아도 검증보다 404가 먼저다
    $this->patchJson("/api/saved-lists/{$others->id}", ['name' => ''])->assertNotFound();
    $this->deleteJson("/api/saved-lists/{$others->id}")->assertNotFound();

    expect($others->fresh()->name)->toBe('강남 맛집');
});

it('처음 만드는 리스트도 기본 리스트와 같은 이름은 막는다', function () {
    // 기본 리스트가 아직 없어도, 만들기 전에 먼저 생기는 기본 리스트와 겹치면 안 된다
    $this->postJson('/api/saved-lists', ['name' => '기본 리스트'])
        ->assertJsonValidationErrors(['name' => '같은 이름의 리스트가 있어요.']);
    expect($this->user->savedLists()->pluck('name')->all())->toBe(['기본 리스트']);

    // 기본 리스트 이름을 바꿨으면 그 이름은 다시 쓸 수 있다
    $this->user->defaultSavedList()->update(['name' => '자주 가는 곳']);
    $this->postJson('/api/saved-lists', ['name' => '기본 리스트'])->assertCreated();
});

it('탈퇴하면 그 회원의 리스트와 담은 가게만 지운다', function () {
    $this->user->saveStore($this->cafe, [$this->user->defaultSavedList()->id]);
    $other = User::factory()->create();
    $otherList = $other->defaultSavedList();
    $other->saveStore($this->cafe, [$otherList->id]);

    $this->deleteJson('/api/user')->assertNoContent();

    $this->assertDatabaseMissing('saved_lists', ['user_id' => $this->user->id]);
    $this->assertDatabaseCount('saved_lists', 1);
    $this->assertDatabaseHas('saved_list_store', ['saved_list_id' => $otherList->id, 'store_id' => $this->cafe->id]);
    $this->assertDatabaseCount('saved_list_store', 1);
});

it('로그인하지 않으면 401을 돌려준다', function (string $method, string $uri) {
    $this->app['auth']->forgetGuards();

    $this->json($method, $uri)->assertUnauthorized();
})->with([
    '리스트 만들기' => ['POST', '/api/saved-lists'],
    '리스트 이름 바꾸기' => ['PATCH', '/api/saved-lists/1'],
    '리스트 지우기' => ['DELETE', '/api/saved-lists/1'],
]);

it('숫자가 아닌 리스트 id는 404를 돌려준다', function (string $method, string $uri) {
    $this->json($method, $uri)->assertNotFound();
})->with([
    '이름 바꾸기' => ['PATCH', '/api/saved-lists/abc'],
    '지우기' => ['DELETE', '/api/saved-lists/abc'],
    '20자리 숫자' => ['DELETE', '/api/saved-lists/99999999999999999999'],
]);
