<?php

use App\Enums\StoreKind;
use App\Models\SavedList;
use App\Models\Store;
use App\Models\User;
use Laravel\Sanctum\Sanctum;

beforeEach(function () {
    $this->travelTo('2026-11-30 09:00:00');

    $this->user = User::factory()->create();
    $this->cafe = Store::factory()
        ->forCategory(['name' => '카페', 'kind' => StoreKind::Cafe])
        ->create(['name' => '하루카페 강남점']);
    $this->cafe->chargeProducts()->create(['amount' => 50000, 'price_won' => 47500]);
    $this->flower = Store::factory()
        ->forCategory(['name' => '꽃집', 'kind' => StoreKind::Shop])
        ->create(['name' => '봄꽃집']);

    Sanctum::actingAs($this->user);
});

// 이 가게를 담을 리스트를 통째로 정한다
function putSaved(Store $store, array $listIds)
{
    return test()->putJson("/api/stores/{$store->id}/saved", ['list_ids' => $listIds]);
}

it('처음 보면 기본 리스트를 하나 만들고 상한을 알려 준다', function () {
    $this->getJson('/api/saved')->assertOk();
    $response = $this->getJson('/api/saved')->assertOk();

    $default = SavedList::sole();

    $response->assertExactJson([
        'lists' => [
            ['id' => $default->id, 'name' => '기본 리스트', 'is_default' => true, 'store_count' => 0],
        ],
        'stores' => [],
        'limits' => ['name_length' => 15, 'list_count' => 20],
    ]);
});

it('담은 가게를 처음 담은 시각이 늦은 순으로 돌려주고, 옮겨도 시각은 그대로다', function () {
    $default = $this->user->defaultSavedList();
    $gangnam = $this->user->savedLists()->create(['name' => '강남 맛집']);

    $this->travelTo('2026-11-30 10:00:00');
    putSaved($this->cafe, [$default->id])->assertOk();

    $this->travelTo('2026-11-30 11:00:00');
    putSaved($this->flower, [$default->id, $gangnam->id])->assertOk();

    // 기본에서 빼고 강남 맛집에 새로 담아도 처음 담은 10시를 이어받는다
    $this->travelTo('2026-11-30 12:00:00');
    putSaved($this->cafe, [$gangnam->id])
        ->assertOk()
        ->assertExactJson(['list_ids' => [$gangnam->id], 'saved_at' => '2026-11-30T10:00:00+09:00']);

    $this->getJson('/api/saved')
        ->assertOk()
        ->assertExactJson([
            'lists' => [
                [
                    'id' => $default->id,
                    'name' => '기본 리스트',
                    'is_default' => true,
                    'store_count' => 1,
                ],
                [
                    'id' => $gangnam->id,
                    'name' => '강남 맛집',
                    'is_default' => false,
                    'store_count' => 2,
                ],
            ],
            'stores' => [
                [
                    'id' => $this->flower->id,
                    'name' => '봄꽃집',
                    'kind' => 'shop',
                    'category' => '꽃집',
                    'category_id' => $this->flower->store_category_id,
                    'max_discount_rate' => null,
                    'list_ids' => [$default->id, $gangnam->id],
                    'saved_at' => '2026-11-30T11:00:00+09:00',
                ],
                [
                    'id' => $this->cafe->id,
                    'name' => '하루카페 강남점',
                    'kind' => 'cafe',
                    'category' => '카페',
                    'category_id' => $this->cafe->store_category_id,
                    'max_discount_rate' => 5,
                    'list_ids' => [$gangnam->id],
                    'saved_at' => '2026-11-30T10:00:00+09:00',
                ],
            ],
            'limits' => ['name_length' => 15, 'list_count' => 20],
        ]);
});

it('빈 배열을 보내면 저장을 취소하고, 다시 담으면 새 시각이다', function () {
    $default = $this->user->defaultSavedList();

    $this->travelTo('2026-11-30 10:00:00');
    putSaved($this->cafe, [$default->id])->assertOk();

    $this->travelTo('2026-11-30 11:00:00');
    putSaved($this->cafe, [])
        ->assertOk()
        ->assertExactJson(['list_ids' => [], 'saved_at' => null]);
    $this->getJson('/api/saved')->assertJsonPath('stores', []);

    $this->travelTo('2026-11-30 12:00:00');
    putSaved($this->cafe, [$default->id])
        ->assertOk()
        ->assertJsonPath('saved_at', '2026-11-30T12:00:00+09:00');
});

it('남의 리스트에는 담을 수 없다', function () {
    $default = $this->user->defaultSavedList();
    $others = User::factory()->create()->defaultSavedList();

    putSaved($this->cafe, [$others->id])->assertUnprocessable()->assertJsonValidationErrors('list_ids.0');
    putSaved($this->cafe, [$default->id, $default->id])->assertUnprocessable();

    $this->assertDatabaseCount('saved_list_store', 0);
});

it('없는 가게는 404를 돌려준다', function () {
    $default = $this->user->defaultSavedList();

    $this->putJson('/api/stores/999/saved', ['list_ids' => [$default->id]])->assertNotFound();
});

it('남의 리스트와 가게는 보이지 않는다', function () {
    $other = User::factory()->create();
    $other->saveStore($this->cafe, [$other->defaultSavedList()->id]);

    $this->getJson('/api/saved')
        ->assertOk()
        ->assertJsonCount(1, 'lists')
        ->assertJsonPath('lists.0.store_count', 0)
        ->assertJsonPath('stores', []);
});

it('기본 리스트는 요청이 겹쳐도 회원마다 하나만 생긴다', function () {
    $default = $this->user->defaultSavedList();

    // 다른 요청이 먼저 만들어서 firstOrCreate의 조회를 놓친 경우: 새로 만들려다 막히고
    // 이미 있는 리스트를 돌려준다
    $again = $this->user->savedLists()
        ->createOrFirst(['is_default' => true], ['name' => SavedList::DEFAULT_NAME]);

    expect($again->id)->toBe($default->id)
        ->and($this->user->savedLists()->count())->toBe(1);
});

it('가게가 지워지면 담은 줄도 지워진다', function () {
    $default = $this->user->defaultSavedList();
    putSaved($this->cafe, [$default->id])->assertOk();

    $this->cafe->delete();

    $this->getJson('/api/saved')
        ->assertOk()
        ->assertJsonPath('stores', [])
        ->assertJsonPath('lists.0.store_count', 0);
});

it('로그인하지 않으면 401을 돌려준다', function (string $method, string $uri) {
    $this->app['auth']->forgetGuards();

    $this->json($method, $uri)->assertUnauthorized();
})->with([
    '저장한 가게 보기' => ['GET', '/api/saved'],
    '가게 담기' => ['PUT', '/api/stores/1/saved'],
]);

it('내가 담기를 바꿔도 같은 가게를 담은 다른 회원의 줄은 그대로다', function () {
    $other = User::factory()->create();
    $otherList = $other->defaultSavedList();
    $other->saveStore($this->cafe, [$otherList->id]);

    $default = $this->user->defaultSavedList();
    putSaved($this->cafe, [$default->id])->assertOk();
    putSaved($this->cafe, [])->assertOk();

    $this->assertDatabaseHas('saved_list_store', ['saved_list_id' => $otherList->id, 'store_id' => $this->cafe->id]);
});
