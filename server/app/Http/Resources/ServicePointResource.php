<?php

namespace App\Http\Resources;

use App\Models\PointLot;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

/**
 * 받은 서비스포인트 묶음 하나. store를 함께 불러서 쓴다
 *
 * @mixin PointLot
 */
class ServicePointResource extends JsonResource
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
            'amount' => $this->amount,  // 받은 포인트. 남은 포인트가 아니다
            'status' => $this->status(),
            // 다 썼어도 기한이 남았으면 준다
            'days_left' => $this->daysLeft(),
            'received_at' => $this->created_at->toIso8601String(),
        ];
    }
}
