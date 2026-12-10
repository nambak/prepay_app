<?php

use App\Filament\Resources\Stores\Pages\ManageStores;
use App\Filament\Resources\Users\Pages\ManageUsers;
use App\Models\PointLot;
use App\Models\Store;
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

    Livewire::test(ManageStores::class)
        ->callAction('create', ['name' => '행복식당 1', 'kind' => 'food'])
        ->assertHasNoActionErrors();

    $this->assertDatabaseHas('stores', ['name' => '행복식당 1', 'kind' => 'food']);
});

it('회원과 가게는 관리자 웹에서 지울 수 없다', function () {
    $this->actingAs(createAdminAccount(), 'admin');

    Livewire::test(ManageUsers::class)
        ->assertActionDoesNotExist(TestAction::make('delete')->table(User::factory()->create()));
    Livewire::test(ManageStores::class)
        ->assertActionDoesNotExist(TestAction::make('delete')->table(Store::factory()->create()));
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
            'kind' => 'cafe',
            'chargeProducts' => [['amount' => 50000, 'price_won' => 50001]],
        ])
        ->assertHasActionErrors(['chargeProducts.0.price_won' => 'lte']);

    $this->assertDatabaseCount('charge_products', 0);
});
