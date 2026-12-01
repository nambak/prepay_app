<?php

namespace App\Http\Resources;

use App\Models\Store;
use Carbon\CarbonImmutable;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

/**
 * 저장한 가게 하나. Store::savedBy()로 고른 가게에 chargeProducts를 함께 불러서 쓴다
 *
 * @mixin Store
 */
class SavedStoreResource extends JsonResource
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
            'kind' => $this->kind,
            'max_discount_rate' => $this->maxDiscountRate(),
            'list_ids' => $this->savedLists->modelKeys(),
            'saved_at' => CarbonImmutable::parse($this->getAttribute('saved_at'))->toIso8601String(),
        ];
    }
}
