<?php

namespace App\Http\Resources;

use App\Models\PointUse;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

/**
 * 이용 내역의 쓰기 1건. withAmountsByType(), withVisitNumber()와 store를 함께 불러서 쓴다
 *
 * @mixin PointUse
 */
class PointUseResource extends JsonResource
{
    /**
     * Transform the resource into an array.
     *
     * @return array<string, mixed>
     */
    public function toArray(Request $request): array
    {
        // 스코프가 select로 더한 값은 모델 속성이 아니어서 getAttribute로 읽는다
        return [
            'id' => $this->id,
            'store_id' => $this->store_id,
            'store_name' => $this->store->name,
            'visit_number' => (int) $this->getAttribute('visit_number'),
            'method' => $this->method,
            'amount' => $this->amount,
            'charge_amount' => (int) $this->getAttribute('charge_amount'),
            'shared_amount' => 0,   // 공유 기능을 만들 때 채운다
            'service_amount' => (int) $this->getAttribute('service_amount'),
            'used_at' => $this->created_at->toIso8601String(),
        ];
    }
}
