<?php

namespace App\Http\Resources;

use App\Models\Store;
use Carbon\CarbonImmutable;
use Illuminate\Http\Request;

/**
 * 저장한 가게 하나. Store::savedBy()로 고른 가게에 chargeProducts를 함께 불러서 쓴다
 *
 * @mixin Store
 */
class SavedStoreResource extends StoreSummaryResource
{
    /**
     * Transform the resource into an array.
     *
     * @return array<string, mixed>
     */
    public function toArray(Request $request): array
    {
        return [
            ...parent::toArray($request),
            'list_ids' => $this->savedLists->modelKeys(),
            'saved_at' => CarbonImmutable::parse($this->getAttribute('saved_at'))->toIso8601String(),
        ];
    }
}
