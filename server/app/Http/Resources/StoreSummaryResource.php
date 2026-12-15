<?php

namespace App\Http\Resources;

use App\Models\Store;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

/**
 * 가게 목록의 한 줄. 가게 찾기와 저장한 가게가 같이 쓴다
 * category와 chargeProducts를 함께 불러서 쓴다
 *
 * @mixin Store
 */
class StoreSummaryResource extends JsonResource
{
    /**
     * Transform the resource into an array.
     *
     * @return array<string, mixed>
     */
    public function toArray(Request $request): array
    {
        return [
            'id' => $this->id,
            'name' => $this->name,
            'kind' => $this->category->kind,
            'category' => $this->category->name,
            'category_id' => $this->store_category_id,
            'max_discount_rate' => $this->maxDiscountRate(),
        ];
    }
}
