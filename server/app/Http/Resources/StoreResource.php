<?php

namespace App\Http\Resources;

use App\Models\Store;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

/**
 * 가게 상세. category와 chargeProducts를 포인트가 작은 순으로 불러서 쓴다
 *
 * @mixin Store
 */
class StoreResource extends JsonResource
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
            'address' => $this->address,
            'phone' => $this->phone,
            'charge_products' => ChargeProductResource::collection($this->chargeProducts),
        ];
    }
}
