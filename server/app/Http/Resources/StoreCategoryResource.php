<?php

namespace App\Http\Resources;

use App\Models\StoreCategory;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

/**
 * 업종 목록의 한 줄. 업종 필터가 사용한다
 *
 * @mixin StoreCategory
 */
class StoreCategoryResource extends JsonResource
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
            'section' => $this->section,
        ];
    }
}
