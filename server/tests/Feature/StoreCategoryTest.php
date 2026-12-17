<?php

use App\Enums\StoreSection;
use App\Models\StoreCategory;
use App\Models\User;
use Laravel\Sanctum\Sanctum;

it('업종 목록은 이름의 가나다 순으로, 구분도 함께 응답에 포함한다', function () {
    // 만든 순서와 가나다 순을 다르게 둔다
    $snack = StoreCategory::factory()->create(['name' => '분식', 'section' => StoreSection::Food]);
    $hair = StoreCategory::factory()->create(['name' => '헤어', 'section' => StoreSection::Life]);
    $korean = StoreCategory::factory()->create(['name' => '한식', 'section' => StoreSection::Food]);
    $bakery = StoreCategory::factory()->create(['name' => '디저트·베이커리', 'section' => StoreSection::Food]);
    Sanctum::actingAs(User::factory()->create());

    $this->getJson('/api/store-categories')
        ->assertOk()
        ->assertExactJson(['categories' => [
            ['id' => $bakery->id, 'name' => '디저트·베이커리', 'section' => 'food'],
            ['id' => $snack->id, 'name' => '분식', 'section' => 'food'],
            ['id' => $korean->id, 'name' => '한식', 'section' => 'food'],
            ['id' => $hair->id, 'name' => '헤어', 'section' => 'life'],
        ]]);
});

it('업종 목록은 로그인해야 볼 수 있다', function () {
    $this->getJson('/api/store-categories')->assertUnauthorized();
});
