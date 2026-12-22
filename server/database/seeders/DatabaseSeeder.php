<?php

namespace Database\Seeders;

use App\Enums\StoreKind;
use App\Enums\StoreSection;
use App\Models\Admin;
use App\Models\PointLot;
use App\Models\Store;
use App\Models\StoreCategory;
use App\Models\User;
use Illuminate\Database\Console\Seeds\WithoutModelEvents;
use Illuminate\Database\Seeder;

class DatabaseSeeder extends Seeder
{
    use WithoutModelEvents;

    /**
     * Seed the application's database.
     */
    public function run(): void
    {
        // User::factory(10)->create();

        // 고객 앱 로그인 계정. 비밀번호는 UserFactory 기본값
        $user = User::factory()->create([
            'name'  => 'Test User',
            'email' => 'test@example.com',
            'phone' => '01012345678',
        ]);

        // 그룹에 초대할 회원. 앱의 회원 찾기에서 번호나 뒤 4자리 + 이름으로 찾는다
        [$seojun, $doyun] = User::factory()->createMany([
            ['name' => '박서준', 'email' => 'seojun@example.com', 'phone' => '01011112222'],
            ['name' => '이도윤', 'email' => 'doyun@example.com', 'phone' => '01033334444'],
            ['name' => '최하은', 'email' => 'haeun@example.com', 'phone' => '01055556666'],
            ['name' => '한지우', 'email' => 'jiwoo@example.com', 'phone' => '01077778888'],
        ]);

        // 테스트 계정이 그룹장인 그룹(박서준은 그룹원, 이도윤은 초대 중)과 테스트 계정이 초대받은 그룹
        $team = $user->createGroup([
            'name'     => '우리 팀',
            'color'    => 'lavender',
            'relation' => 'team',
        ], [$seojun->id, $doyun->id]);
        $team->accept($seojun);
        $seojun->createGroup([
            'name'     => '주말 등산',
            'color'    => 'mint',
            'relation' => 'club',
        ], [$user->id]);

        // 관리자 웹(/admin) 로그인용. 비밀번호는 테스트의 createAdminAccount()와 같다
        Admin::create([
            'name'     => '관리자',
            'email'    => 'admin@example.com',
            'password' => 'password1234',
        ]);

        // 업종. FOOD 목록에 아래 가게와 가게 줄이 쓰는 업종을 더했다
        // 구분은 FOOD 목록에 없는 헤어·꽃집만 LIFE
        $categories = collect([
            '한식'       => StoreKind::Food,
            '분식'       => StoreKind::Food,
            '아시안'      => StoreKind::Food,
            '양식'       => StoreKind::Food,
            '샐러드'      => StoreKind::Food,
            '주점'       => StoreKind::Food,
            '치킨'       => StoreKind::Food,
            '카페'       => StoreKind::Cafe,
            '디저트·베이커리' => StoreKind::Bakery,
            '떡집'       => StoreKind::Bakery,
            '헤어'       => StoreKind::Beauty,
            '반찬'       => StoreKind::Shop,
            '과일'       => StoreKind::Shop,
            '마트'       => StoreKind::Shop,
            '정육'       => StoreKind::Shop,
            '식료품점'     => StoreKind::Shop,
            '꽃집'       => StoreKind::Shop,
        ])->map(fn(StoreKind $kind, string $name) => StoreCategory::create([
            'name'    => $name,
            'kind'    => $kind,
            'section' => in_array($name, ['헤어', '꽃집']) ? StoreSection::Life : StoreSection::Food,
        ]));

        // 테스트 계정의 포인트. 시안 05-01·05-08과 비슷하게 넣는다.
        $restaurant = Store::factory()->create([
            'name'              => '행복식당 1',
            'store_category_id' => $categories['한식']->id,
            'address'           => '서울시 행복구 행복로 45',
            'phone'             => '02-1234-5678',
        ]);
        $cafe = Store::factory()->create([
            'name'              => '하루카페2',
            'store_category_id' => $categories['카페']->id,
            'address'           => '서울시 행복구 하늘로 12 2층',
            'phone'             => '02-2345-6789',
        ]);
        $sandwich = Store::factory()->create([
            'name'              => '행복샌드위치',
            'store_category_id' => $categories['양식']->id,
            'address'           => '서울시 행복구 행복로 78',
            'phone'             => '02-3456-7890',
        ]);
        $flower = Store::factory()->create([
            'name'              => '봄꽃집',
            'store_category_id' => $categories['꽃집']->id,
            'address'           => '서울시 행복구 하늘로 30',
            'phone'             => '02-4567-8901',
        ]);
        // 포인트도 충전 상품도 없는 가게(가게찾기에서 할인 배지가 없는 라인)
        Store::factory()->create([
            'name'              => '아침베이커리',
            'store_category_id' => $categories['디저트·베이커리']->id,
            'address'           => '서울시 행복구 하늘로 5',
        ]);

        // 충전 상품. 아래 포인트 묶음의 충전 금액·낸 돈과 맞춘다.
        $restaurant->chargeProducts()->createMany([
            ['amount' => 50000, 'price_won' => 45000],
            ['amount' => 150000, 'price_won' => 127500],
        ]);
        $cafe->chargeProducts()->createMany([
            ['amount' => 50000, 'price_won' => 47500],
            ['amount' => 100000, 'price_won' => 80000],
        ]);
        $sandwich->chargeProducts()->create(['amount' => 100000, 'price_won' => 90000]);
        $flower->chargeProducts()->create(['amount' => 50000, 'price_won' => 45500]);

        PointLot::factory()->for($user)->for($restaurant)->create(['amount' => 150000, 'balance' => 150000, 'paid_won' => 127500]);
        PointLot::factory()->for($user)->for($restaurant)->service()->create(['amount' => 30000, 'balance' => 30000, 'expires_on' => today()->addYear()]);
        PointLot::factory()->for($user)->for($cafe)->create(['amount' => 100000, 'balance' => 100000, 'paid_won' => 80000]);
        PointLot::factory()->for($user)->for($sandwich)->create(['amount' => 100000, 'balance' => 100000, 'paid_won' => 90000]);
        // 두 번 써서 충전포인트가 70,000P 남는다. 서비스포인트부터 빠지므로 서비스포인트는 쓴 다음에 만든다.
        $user->usePoints($sandwich, 18000);
        $user->usePoints($sandwich, 12000);
        PointLot::factory()->for($user)->for($sandwich)->service()->create(['amount' => 20000, 'balance' => 20000]);
        // 다 쓴 가게(05-08 이전 가게)
        PointLot::factory()->for($user)->for($flower)->create(['amount' => 50000, 'balance' => 50000, 'paid_won' => 45500]);
        $user->usePoints($flower, 50000);
    }
}
