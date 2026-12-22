<?php

use App\Models\User;
use Laravel\Sanctum\Sanctum;

beforeEach(function () {
    $this->user = User::factory()->create(['name' => '김하나', 'phone' => '01012345678']);
    $this->seojun = User::factory()->create(['name' => '박서준', 'phone' => '01011112222']);

    $this->uri = '/api/users/search';

    Sanctum::actingAs($this->user);
});

it('전체 번호로 회원을 찾고 이름과 번호는 가려서 준다', function () {
    $phoneNumbers = ['01011112222', '010-1111-2222', ' 010 1111 2222 '];

    // 전체 번호로 찾을 때는 이름을 보지 않는다
    foreach ($phoneNumbers as $phone) {
        $this->postJson($this->uri, ['phone' => $phone, 'name' => '아무개'])
            ->assertOk()
            ->assertExactJson(['users' => [
                [
                    'id' => $this->seojun->id,
                    'name' => '박*준',
                    'phone' => '010-****-2222',
                ],
            ]]);
    }

    $this->postJson($this->uri, ['phone' => '01099990000'])
        ->assertOk()
        ->assertExactJson(['users' => []]);
});

it('뒤 4자리로 찾을 때는 이름도 같아야 한다', function () {
    $other = User::factory()->create(['name' => '박서준', 'phone' => '01055552222']);
    User::factory()->create(['name' => '이도윤', 'phone' => '01077772222']);

    $this->postJson($this->uri, ['phone' => '2222', 'name' => '박서준'])
        ->assertOk()
        ->assertExactJson(['users' => [
            [
                'id' => $this->seojun->id,
                'name' => '박*준',
                'phone' => '010-****-2222',
            ],
            [
                'id' => $other->id,
                'name' => '박*준',
                'phone' => '010-****-2222',
            ],
        ]]);

    $this->postJson($this->uri, ['phone' => '2222', 'name' => '박서'])
        ->assertOk()
        ->assertExactJson(['users' => []]);
    $this->postJson($this->uri, ['phone' => '2222'])
        ->assertJsonValidationErrors(['name' => '뒤 4자리로 찾을 때는 이름도 입력해 주세요.']);
});

it('번호는 숫자 4자리이거나 10~11자리여야 한다', function () {
    $phoneNumbers = ['', '222', '22222', '010111122', '010111122223', '010111122a', '２２２２', ['2222']];

    foreach ($phoneNumbers as $phone) {
        $this->postJson($this->uri, ['phone' => $phone, 'name' => '박서준'])
            ->assertJsonValidationErrors(['phone']);
    }

    // 10자리 번호
    $old = User::factory()->create(['name' => '최하은', 'phone' => '0111234567']);
    $this->postJson($this->uri, ['phone' => '011-123-4567'])
        ->assertOk()
        ->assertExactJson(['users' => [
            [
                'id' => $old->id,
                'name' => '최*은',
                'phone' => '011-****-4567',
            ],
        ]]);
});

it('나와 탈퇴한 회원은 나오지 않는다', function () {
    $this->postJson($this->uri, ['phone' => '01012345678'])
        ->assertOk()
        ->assertExactJson(['users' => []]);
    $this->postJson($this->uri, ['phone' => '5678', 'name' => '김하나'])
        ->assertOk()
        ->assertExactJson(['users' => []]);

    $this->seojun->withdraw();
    expect($this->seojun->fresh()->phone)->toBeNull();
    $this->postJson($this->uri, ['phone' => '01011112222'])
        ->assertOk()
        ->assertExactJson(['users' => []]);
});

it('이름은 첫 글자와 끝 글자만 남기고 가린다', function (string $name, string $masked) {
    User::factory()->create(['name' => $name, 'phone' => '01033334444']);

    $this->postJson($this->uri, ['phone' => '01033334444'])
        ->assertJsonPath('users.0.name', $masked);
})->with([
    ['남궁민수', '남**수'],
    ['이도윤', '이*윤'],
    ['김솔', '김*'],
    ['솔', '*'],
    ['Test User', 'T*******r'],
]);

it('회원 찾기는 한 사람이 1분에 30번까지다', function () {
    $range = range(1, 30);

    foreach ($range as $ignored) {
        $this->postJson($this->uri, ['phone' => '01011112222'])
            ->assertOk();
    }

    $this->postJson($this->uri, ['phone' => '01011112222'])
        ->assertTooManyRequests();

    // 다른 회원은 따로 센다
    Sanctum::actingAs($this->seojun);
    $this->postJson($this->uri, ['phone' => '01012345678'])
        ->assertOk();
});

it('로그인하지 않으면 회원을 찾을 수 없다', function () {
    $this->app['auth']->forgetGuards();
    $this->postJson('/api/users/search', ['phone' => '01011112222'])
        ->assertUnauthorized();
});
