<?php

use App\Http\Controllers\AuthController;
use App\Http\Controllers\ChargeController;
use App\Http\Controllers\GroupController;
use App\Http\Controllers\PointHistoryController;
use App\Http\Controllers\PointUseController;
use App\Http\Controllers\SavedListController;
use App\Http\Controllers\SavedStoreController;
use App\Http\Controllers\StoreCategoryController;
use App\Http\Controllers\StoreController;
use App\Http\Controllers\UserSearchController;
use App\Http\Controllers\WalletController;
use Illuminate\Support\Facades\Route;

// 가게·리스트·그룹 경로의 id는 18자리까지의 숫자만 받는다. PostgreSQL은 'abc'나 bigint(19자리)를 넘는 수를
// id와 비교하면 쿼리 오류(500)를 내서, 경로에서 404로 끝낸다
Route::patterns([
    'store' => '[0-9]{1,18}',
    'saved_list' => '[0-9]{1,18}',
    'group' => '[0-9]{1,18}',
]);

// 같은 이메일 + IP로 1분에 5번까지 (AppServiceProvider의 'login', 비밀번호 무작위 대입 방지)
Route::post('/login', [AuthController::class, 'login'])->middleware('throttle:login');

// 여기부터는 로그인해서 받은 토큰이 있어야 함.
Route::middleware('auth:sanctum')->group(function () {
    Route::get('/user', [AuthController::class, 'show']);
    Route::post('/logout', [AuthController::class, 'logout']);
    Route::get('/wallet', WalletController::class);
    Route::get('/stores', [StoreController::class, 'index']);
    Route::get('/stores/{store}', [StoreController::class, 'show']);
    Route::get('/store-categories', StoreCategoryController::class);

    // 탈퇴: 개인정보를 비우고 모든 기기의 토큰과 저장 리스트를 지움.
    Route::delete('/user', [AuthController::class, 'withdraw']);

    // 가짜 결제로 충전한다. PG사를 붙이는 일은 TODO.
    Route::post('/stores/{store}/charges', ChargeController::class);

    // 고객차감: 고객이 입력한 금액만큼 바로 차감한다.
    Route::post('/stores/{store}/uses', PointUseController::class);

    // 전화번호로 회원 찾기. 번호가 접속 기록에 남지 않게 본문으로 받는다. 한 사람이 1분에 30번까지
    Route::post('/users/search', UserSearchController::class)->middleware('throttle:30,1');

    // 그룹: 내 그룹과 초대받은 그룹, 만들기, 상세, 그룹원 목록, 초대
    Route::get('/groups', [GroupController::class, 'index']);
    Route::post('/groups', [GroupController::class, 'store']);
    Route::get('/groups/{group}', [GroupController::class, 'show']);
    Route::get('/groups/{group}/members', [GroupController::class, 'members']);
    Route::post('/groups/{group}/invitations', [GroupController::class, 'invite']);

    // 받은 초대를 수락(PUT)하거나 거절(DELETE)
    Route::put('/groups/{group}/invitation', [GroupController::class, 'accept']);
    Route::delete('/groups/{group}/invitation', [GroupController::class, 'decline']);

    // 포인트 내역: 기간(year, month)로 조회한 기록
    Route::get('/history/charges', [PointHistoryController::class, 'charges']);
    Route::get('/history/uses', [PointHistoryController::class, 'uses']);
    Route::get('/history/service', [PointHistoryController::class, 'service']);

    // 저장한 가게: 내 리스트와 담은 가게, 가게를 담을 리스트 정하기
    Route::get('/saved', [SavedStoreController::class, 'index']);
    Route::put('/stores/{store}/saved', [SavedStoreController::class, 'update']);

    // 저장 리스트 만들기·이름 바꾸기·지우기
    Route::apiResource('saved-lists', SavedListController::class)->only(['store', 'update', 'destroy']);
});
