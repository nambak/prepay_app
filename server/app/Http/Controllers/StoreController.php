<?php

namespace App\Http\Controllers;

use App\Http\Resources\StoreResource;
use App\Http\Resources\StoreSummaryResource;
use App\Models\Store;
use Illuminate\Http\Resources\Json\AnonymousResourceCollection;

class StoreController extends Controller
{
    /**
     * 가게 목록: 모든 가게를 한 번에 돌려준다. 지역·거리 정렬을 만들 때 페이지로 나눈다.
     *
     * @return array{stores: AnonymousResourceCollection}
     */
    public function index(): array
    {
        $stores = Store::with(['category', 'chargeProducts'])->orderBy('id')->get();

        return ['stores' => StoreSummaryResource::collection($stores)];
    }

    /**
     * 가게 상세: 가게 정보와 충전 상품(포인트가 작은 순).
     */
    public function show(Store $store): StoreResource
    {
        return new StoreResource(
            $store->load([
                'category',
                'chargeProducts' => fn ($query) => $query->orderBy('amount'),
            ])
        );
    }
}
