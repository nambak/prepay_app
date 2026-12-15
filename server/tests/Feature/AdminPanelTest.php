<?php

use App\Enums\StoreKind;
use App\Enums\StoreSection;
use App\Filament\Resources\PointUses\Pages\ManagePointUses;
use App\Filament\Resources\PointUses\Widgets\PointUseStats;
use App\Filament\Resources\StoreCategories\Pages\ManageStoreCategories;
use App\Filament\Resources\Stores\Pages\ManageStores;
use App\Filament\Resources\Users\Pages\ManageUsers;
use App\Models\PointLot;
use App\Models\Store;
use App\Models\StoreCategory;
use App\Models\User;
use Filament\Actions\Testing\TestAction;
use Filament\Forms\Components\Repeater;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Livewire\Livewire;

uses(RefreshDatabase::class);

it('로그인 하지 않으면 관리자 로그인 화면으로 이동', function () {
    $this->get('/admin')->assertRedirect('/admin/login');
});

it('고객 계정으로는 관리자 웹에 들어갈 수 없다', function () {
    $this->actingAs(User::factory()->create())
        ->get('/admin')
        ->assertRedirect('/admin/login');
});

it('관리자는 관리자 웹에 들어갈 수 있어야 한다', function () {
    $admin = createAdminAccount();

    $this->actingAs($admin, 'admin')->get('/admin')->assertOk();
});

it('관리자는 회원 목록을 볼 수 있다', function () {
    $admin = createAdminAccount();

    User::factory()->create(['email' => 'customer@example.com']);

    $this->actingAs($admin, 'admin')
        ->get('/admin/users')
        ->assertOk()
        ->assertSee('customer@example.com')
        ->assertSee('가입일');
});

it('관리자 회원 검색은 대소문자를 가리지 않는다', function () {
    $this->actingAs(createAdminAccount(), 'admin');

    $hana = User::factory()->create(['name' => '하나', 'email' => 'hana@example.com']);
    $minsu = User::factory()->create(['name' => '민수', 'email' => 'minsu@example.com']);

    Livewire::test(ManageUsers::class)
        ->searchTable('HANA')
        ->assertCanSeeTableRecords([$hana])
        ->assertCanNotSeeTableRecords([$minsu]);
});

it('관리자는 가게를 추가할 수 있다', function () {
    $this->actingAs(createAdminAccount(), 'admin');

    $korean = StoreCategory::factory()->create(['name' => '한식']);

    Livewire::test(ManageStores::class)
        ->callAction('create', [
            'name' => '행복식당 1',
            'store_category_id' => $korean->id,
        ])
        ->assertHasNoActionErrors();

    $this->assertDatabaseHas('stores', [
        'name' => '행복식당 1',
        'store_category_id' => $korean->id,
    ]);
});

it('관리자 가게 목록은 업종 이름을 보여 준다', function () {
    $admin = createAdminAccount();
    Store::factory()->forCategory(['name' => '디저트·베이커리'])->create();

    $this->actingAs($admin, 'admin')
        ->get('/admin/stores')
        ->assertOk()
        ->assertSee('디저트·베이커리');
});

it('회원과 가게, 업종은 관리자 웹에서 지울 수 없다', function () {
    $this->actingAs(createAdminAccount(), 'admin');

    Livewire::test(ManageUsers::class)
        ->assertActionDoesNotExist(TestAction::make('delete')->table(User::factory()->create()));
    Livewire::test(ManageStores::class)
        ->assertActionDoesNotExist(TestAction::make('delete')->table(Store::factory()->create()));
    Livewire::test(ManageStoreCategories::class)
        ->assertActionDoesNotExist(TestAction::make('delete')->table(StoreCategory::factory()->create()));
});

it('관리자는 업종을 추가하고 고칠 수 있다', function () {
    $this->actingAs(createAdminAccount(), 'admin');

    Livewire::test(ManageStoreCategories::class)
        ->callAction('create', ['name' => '헤어', 'section' => 'life', 'kind' => 'beauty'])
        ->assertHasNoActionErrors();

    $hair = StoreCategory::firstWhere('name', '헤어');
    expect($hair->section)->toBe(StoreSection::Life)
        ->and($hair->kind)->toBe(StoreKind::Beauty);

    // 이름을 그대로 두고 고쳐도 겹친다고 막지 않는다
    Livewire::test(ManageStoreCategories::class)
        ->callAction(TestAction::make('edit')->table($hair), ['section' => 'food', 'kind' => 'shop'])
        ->assertHasNoActionErrors();

    $hair->refresh();
    expect($hair->section)->toBe(StoreSection::Food)
        ->and($hair->kind)->toBe(StoreKind::Shop);
});

it('이름이 겹치는 업종은 만들 수 없다', function () {
    $this->actingAs(createAdminAccount(), 'admin');
    StoreCategory::factory()->create(['name' => '한식']);

    Livewire::test(ManageStoreCategories::class)
        ->callAction('create', ['name' => '한식', 'section' => 'food', 'kind' => 'food'])
        ->assertHasActionErrors(['name' => 'unique']);

    $this->assertDatabaseCount('store_categories', 1);
});

it('구분을 고르지 않으면 업종을 만들 수 없다', function () {
    $this->actingAs(createAdminAccount(), 'admin');

    Livewire::test(ManageStoreCategories::class)
        ->callAction('create', ['name' => '헤어', 'kind' => 'beauty'])
        ->assertHasActionErrors(['section' => 'required']);

    $this->assertDatabaseCount('store_categories', 0);
});

it('관리자 업종 목록은 구분을 보여 준다', function () {
    $admin = createAdminAccount();
    StoreCategory::factory()->create(['name' => '헤어', 'section' => StoreSection::Life]);

    $this->actingAs($admin, 'admin')
        ->get('/admin/store-categories')
        ->assertOk()
        ->assertSee('LIFE');
});

it('관리자는 포인트 목록에서 회원·가게·남은 포인트를 볼 수 있다', function () {
    $admin = createAdminAccount();

    PointLot::factory()
        ->for(User::factory()->create(['name' => '김하나']))
        ->for(Store::factory()->create(['name' => '하루카페2']))
        ->create(['balance' => 20000]);

    $this->actingAs($admin, 'admin')
        ->get('/admin/point-lots')
        ->assertOk()
        ->assertSee('김하나')
        ->assertSee('하루카페2')
        ->assertSee('20,000P');
});

it('관리자는 웹 탈퇴 요청을 받은 회원을 탈퇴 처리할 수 있다', function () {
    $this->actingAs(createAdminAccount(), 'admin');
    $user = User::factory()->create();
    $user->createToken('app');

    Livewire::test(ManageUsers::class)
        ->callAction(TestAction::make('withdraw')->table($user))
        ->assertHasNoActionErrors();

    $user->refresh();
    expect($user->withdrawn_at)->not->toBeNull()
        ->and($user->email)->toBeNull()
        ->and($user->tokens()->count())->toBe(0);
});

it('관리자는 가게를 추가하면서 충전 상품을 넣을 수 있다.', function () {
    $this->actingAs(createAdminAccount(), 'admin');
    Repeater::fake();

    Livewire::test(ManageStores::class)
        ->callAction('create', [
            'name' => '하루카페 강남점',
            'kind' => 'cafe',
            'store_category_id' => StoreCategory::factory()->create()->id,
            'chargeProducts' => [['amount' => 50000, 'price_won' => 47500]],
        ])
        ->assertHasNoActionErrors();

    $this->assertDatabaseHas('charge_products', [
        'store_id' => Store::where('name', '하루카페 강남점')->value('id'),
        'amount' => 50000,
        'price_won' => 47500,
    ]);
});

it('충전 상품의 내는 돈은 충전 포인트보다 클 수 없다', function () {
    $this->actingAs(createAdminAccount(), 'admin');
    Repeater::fake();

    Livewire::test(ManageStores::class)
        ->callAction('create', [
            'name' => '하루카페 강남점',
            'store_category_id' => StoreCategory::factory()->create()->id,
            'chargeProducts' => [['amount' => 50000, 'price_won' => 50001]],
        ])
        ->assertHasActionErrors(['chargeProducts.0.price_won' => 'lte']);

    $this->assertDatabaseCount('charge_products', 0);
});

it('관리자 차감 내역은 처음에 오늘 차감만 최신 순으로 보여 준다', function () {
    $this->actingAs(createAdminAccount(), 'admin');
    $user = User::factory()->create();
    $store = Store::factory()->create();
    PointLot::factory()->for($user)->for($store)->create();

    $useAt = function (string $time) use ($user, $store) {
        $this->travelTo($time);

        return $user->usePoints($store, 1000);
    };

    // 오늘 바로 앞뒤 1초는 빠진다
    $yesterday = $useAt('2026-12-12 23:59:59');
    $first = $useAt('2026-12-13 00:00:00');
    $last = $useAt('2026-12-13 23:59:59');
    $tomorrow = $useAt('2026-12-14 00:00:00');
    $this->travelTo('2026-12-13 12:00:00');

    Livewire::test(ManagePointUses::class)
        ->assertCanSeeTableRecords([$last, $first], inOrder: true)
        ->assertCanNotSeeTableRecords([$yesterday, $tomorrow]);
});

it('관리자 차감 내역은 가게와 날짜로 거를 수 있다', function () {
    $this->actingAs(createAdminAccount(), 'admin');
    $user = User::factory()->create();
    $cafe = Store::factory()->create();
    $restaurant = Store::factory()->create();
    PointLot::factory()->for($user)->for($cafe)->create();
    PointLot::factory()->for($user)->for($restaurant)->create();

    $this->travelTo('2026-12-12 10:00:00');
    $cafeYesterday = $user->usePoints($cafe, 1000);
    $this->travelTo('2026-12-13 10:00:00');
    $cafeToday = $user->usePoints($cafe, 1000);
    $restaurantToday = $user->usePoints($restaurant, 1000);

    Livewire::test(ManagePointUses::class)
        ->filterTable('store', $cafe->id)
        ->assertCanSeeTableRecords([$cafeToday])
        ->assertCanNotSeeTableRecords([$restaurantToday, $cafeYesterday])
        ->filterTable('date', ['date' => '2026-12-12'])
        ->assertCanSeeTableRecords([$cafeYesterday])
        ->assertCanNotSeeTableRecords([$cafeToday, $restaurantToday]);
});

it('관리자 차감 내역의 한 줄은 시간, 손님, 가게, 쓴 포인트와 종류별 포인트, 방식을 보여 준다', function () {
    $admin = createAdminAccount();
    $user = User::factory()->create(['name' => '김하나']);
    $store = Store::factory()->create(['name' => '하루카페2']);
    PointLot::factory()->for($user)->for($store)->service()->create(['amount' => 3000, 'balance' => 3000]);
    PointLot::factory()->for($user)->for($store)->create();

    $this->travelTo('2026-12-13 14:03:00');
    $user->usePoints($store, 18800);    // 서비스 3,000 + 충전 15,800
    $this->travelTo('2026-12-13 15:00:00');
    $chargeOnly = $user->usePoints($store, 1200);

    $this->actingAs($admin, 'admin')
        ->get('/admin/point-uses')
        ->assertOk()
        ->assertSeeInOrder(['14:03', '김하나', '하루카페2', '18,800P', '3,000P', '15,800P', '고객차감']);

    // 서비스포인트를 쓰지 않았으면 0이다
    Livewire::test(ManagePointUses::class)
        ->assertTableColumnFormattedStateSet('service_amount', '0P', $chargeOnly);
});

it('관리자 차감 내역에서 탈퇴한 손님은 탈퇴한 회원으로 보인다', function () {
    $admin = createAdminAccount();
    $user = User::factory()->create();
    $store = Store::factory()->create();
    PointLot::factory()->for($user)->for($store)->create();
    $user->usePoints($store, 1000);
    $user->withdraw();

    $this->actingAs($admin, 'admin')
        ->get('/admin/point-uses')
        ->assertOk()
        ->assertSee('탈퇴한 회원');
});

it('차감 내역은 관리자 웹에서 만들거나 고치거나 지울 수 없다', function () {
    $this->actingAs(createAdminAccount(), 'admin');
    $user = User::factory()->create();
    $store = Store::factory()->create();
    PointLot::factory()->for($user)->for($store)->create();
    $use = $user->usePoints($store, 1000);

    Livewire::test(ManagePointUses::class)
        ->assertActionDoesNotExist('create')
        ->assertActionDoesNotExist(TestAction::make('edit')->table($use))
        ->assertActionDoesNotExist(TestAction::make('delete')->table($use));
});

it('관리자 차감 내역의 합계 카드는 거른 날과 가게의 쓴 포인트 합계와 건수를 보여 준다', function () {
    $this->actingAs(createAdminAccount(), 'admin');
    $user = User::factory()->create();
    $cafe = Store::factory()->create();
    $restaurant = Store::factory()->create();
    $empty = Store::factory()->create();
    PointLot::factory()->for($user)->for($cafe)->create();
    PointLot::factory()->for($user)->for($restaurant)->create();

    $this->travelTo('2026-12-12 10:00:00');
    $user->usePoints($cafe, 7000);  // 어제는 빠진다
    $this->travelTo('2026-12-13 10:00:00');
    $user->usePoints($cafe, 18800);
    $user->usePoints($cafe, 1200);
    $user->usePoints($restaurant, 5000);

    $statsFor = fn (?Store $store) => Livewire::test(PointUseStats::class, [
        'tableFilters' => [
            'date' => ['date' => '2026-12-13'],
            'store' => ['value' => $store?->id],
        ]]);

    $statsFor($cafe)->assertSeeInOrder(['20,000P', '2건']);
    $statsFor(null)->assertSeeInOrder(['25,000P', '3건']);   // 가게를 고르지 않으면 모든 가게
    $statsFor($empty)->assertSeeInOrder(['0P', '0건']);
});
