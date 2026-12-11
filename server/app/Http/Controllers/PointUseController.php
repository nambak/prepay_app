<?php

namespace App\Http\Controllers;

use App\Http\Resources\PointUseResultResource;
use App\Models\PointUse;
use App\Models\Store;
use App\Models\User;
use Illuminate\Container\Attributes\CurrentUser;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class PointUseController extends Controller
{
    public function __invoke(Request $request, Store $store, #[CurrentUser] User $user): JsonResponse
    {
        $validated = $request->validate([
            'amount' => ['required', 'integer', 'min:1'],
        ]);

        $use = $user->usePoints($store, $validated['amount']);

        // 종류별로 쓴 포인트는 이용 내역과 같은 스코프로 다시 읽는다. 다시 읽은 모델은 새로 만든 것으로 보지 않아서 201을 직접 정한다
        return (new PointUseResultResource(
            PointUse::withAmountsByType()->findOrFail($use->id)->setRelation('store', $store),
            balance: (int) $user->pointLots()->where('store_id', $store->id)->usable()->sum('balance'),
            visitCount: $user->pointUses()->where('store_id', $store->id)->count(),
        ))->response()->setStatusCode(201);
    }
}
