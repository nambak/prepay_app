<?php

namespace App\Http\Resources;

use App\Models\PointLot;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

/**
 * 지갑의 포인트 한 줄. 묶음 하나가 한 줄이다
 *
 * @mixin PointLot
 */
class WalletItemResource extends JsonResource
{
    /**
     * Transform the resource into an array.
     *
     * @return array<string, mixed>
     */
    public function toArray(Request $request): array
    {
        return [
            'type' => $this->type,
            'amount' => $this->balance,
            'days_left' => $this->daysLeft(),
        ];
    }
}
