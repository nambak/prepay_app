<?php

namespace App\Http\Resources;

use App\Models\PointUse;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

/**
 * 쓰기를 마친 뒤 보여 줄 내용. withAmountsByType()과 store를 함께 불러서 쓴다.
 * 남은 포인트와 방문 횟수는 쓰기 기록의 값이 아니라서 컨트롤러가 계산해 넘긴다
 *
 * @mixin PointUse
 */
class PointUseResultResource extends JsonResource
{
    public function __construct(PointUse $use, private readonly int $balance, private readonly int $visitCount)
    {
        parent::__construct($use);
    }

    /**
     * Transform the resource into an array.
     *
     * @return array<string, mixed>
     */
    public function toArray(Request $request): array
    {
        return [
            'id' => $this->id,
            'store_name' => $this->store->name,
            'amount' => $this->amount,
            'service_amount' => (int) $this->getAttribute('service_amount'),
            'charge_amount' => (int) $this->getAttribute('charge_amount'),
            'balance' => $this->balance,
            'visit_count' => $this->visitCount,
            'used_at' => $this->created_at->toIso8601String(),
        ];
    }
}
