<?php

namespace App\Http\Resources;

use App\Models\ChargeProduct;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

/**
 * 충전 상품 하나
 *
 * @mixin ChargeProduct
 */
class ChargeProductResource extends JsonResource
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
            'amount' => $this->amount,
            'price_won' => $this->price_won,
            'discount_rate' => $this->discountRate(),
        ];
    }
}
