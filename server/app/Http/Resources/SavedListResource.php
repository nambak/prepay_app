<?php

namespace App\Http\Resources;

use App\Models\SavedList;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

/**
 * 저장 리스트 하나. store_count는 withCount('stores')로 불러서 쓴다.
 *
 * @mixin SavedList
 */
class SavedListResource extends JsonResource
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
            'is_default' => $this->is_default,
            'store_count' => $this->stores_count,
        ];
    }
}
