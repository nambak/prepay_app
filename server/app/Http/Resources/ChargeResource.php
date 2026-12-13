<?php

namespace App\Http\Resources;

use App\Models\PointLot;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

/**
 * 충전 묶음 하나. 충전 완료와 결제 내역이 같이 쓴다. store를 함께 불러서 쓴다
 *
 * @mixin PointLot
 */
class ChargeResource extends JsonResource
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
            'store_id' => $this->store_id,
            'store_name' => $this->store->name,
            'amount' => $this->amount,
            'paid_won' => $this->paid_won,
            'charged_at' => $this->created_at->toIso8601String(),
        ];
    }
}
