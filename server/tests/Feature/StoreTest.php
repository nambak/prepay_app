<?php

use App\Enums\StoreKind;
use App\Models\Store;
use App\Models\User;
use Illuminate\Database\QueryException;
use Laravel\Sanctum\Sanctum;

it('가게 목록은 가게마다 가장 큰 할인율을 함께 준다', function () {
    $cafe = Store::factory()
        ->forCategory(['name' => '카페', 'kind' => StoreKind::Cafe])
        ->create(['name' => '하루카페 강남점']);
    $cafe->chargeProducts()->createMany([
        ['amount' => 50000, 'price_won' => 47500],
        ['amount' => 100000, 'price_won' => 80000],
    ]);
    $flower = Store::factory()
        ->forCategory(['name' => '꽃집', 'kind' => StoreKind::Shop])
        ->create(['name' => '봄꽃집']);
    Sanctum::actingAs(User::factory()->create());

    $this->getJson('/api/stores')
        ->assertOk()
        ->assertExactJson(['stores' => [
            [
                'id' => $cafe->id,
                'name' => '하루카페 강남점',
                'kind' => 'cafe',
                'category' => '카페',
                'category_id' => $cafe->store_category_id,
                'max_discount_rate' => 20,
            ],
            [
                'id' => $flower->id,
                'name' => '봄꽃집',
                'kind' => 'shop',
                'category' => '꽃집',
                'category_id' => $flower->store_category_id,
                'max_discount_rate' => null,
            ],
        ]]);
});

it('가게 상세는 충전 상품을 포인트가 작은 순으로 주고, 할인율의 소수점은 버린다', function () {
    $cafe = Store::factory()->forCategory(['name' => '카페', 'kind' => StoreKind::Cafe])->create([
        'name' => '하루카페 강남점',
        'address' => '서울시 행복구 행복로 123 1층',
        'phone' => '02-1234-5678',
    ]);
    [$large, $small] = $cafe->chargeProducts()->createMany([
        ['amount' => 100000, 'price_won' => 80000],
        ['amount' => 30000, 'price_won' => 27100],  // 9.66%
    ]);
    Sanctum::actingAs(User::factory()->create());

    $this->getJson("/api/stores/{$cafe->id}")
        ->assertOk()
        ->assertExactJson([
            'id' => $cafe->id,
            'name' => '하루카페 강남점',
            'kind' => 'cafe',
            'category' => '카페',
            'category_id' => $cafe->store_category_id,
            'address' => '서울시 행복구 행복로 123 1층',
            'phone' => '02-1234-5678',
            'charge_products' => [
                ['id' => $small->id, 'amount' => 30000, 'price_won' => 27100, 'discount_rate' => 9],
                ['id' => $large->id, 'amount' => 100000, 'price_won' => 80000, 'discount_rate' => 20],
            ],
        ]);
});

it('가게가 쓰는 업종은 지울 수 없다', function () {
    $store = Store::factory()->create();

    expect(fn () => $store->category->delete())->toThrow(QueryException::class);
});

it('가게 목록과 상세는 로그인해야 볼 수 있다', function () {
    $store = Store::factory()->create();

    $this->getJson('/api/stores')->assertUnauthorized();
    $this->getJson("/api/stores/{$store->id}")->assertUnauthorized();
});

it('숫자가 아닌 가게 id는 404를 돌려준다', function (string $method, string $uri) {
    Sanctum::actingAs(User::factory()->create());

    $this->json($method, $uri)->assertNotFound();
})->with([
    '가게 보기' => ['GET', '/api/stores/abc'],
    '충전' => ['POST', '/api/stores/abc/charges'],
    '쓰기' => ['POST', '/api/stores/abc/uses'],
    '저장' => ['PUT', '/api/stores/abc/saved'],
    '소수점' => ['GET', '/api/stores/1.5'],
    '19자리 숫자' => ['GET', '/api/stores/9999999999999999999'],
]);
