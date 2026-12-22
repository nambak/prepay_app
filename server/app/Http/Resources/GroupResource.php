<?php

namespace App\Http\Resources;

use App\Models\Group;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

/**
 * 내가 그룹원인 그룹. members를 불러 둔 뒤에 쓴다
 *
 * @mixin Group
 */
class GroupResource extends JsonResource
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
            'color' => $this->color,
            'relation' => $this->relation,
            'relation_label' => $this->relation_label,
            'is_owner' => $this->owner_id === $request->user()->id,
            'member_count' => $this->members->count(),
            // 그룹장부터 들어온 순서로 앞의 몇 명. 목록의 머리글자 원과 "{이름} 외 N명"에 표시
            'member_names' => $this->members->take(Group::MEMBER_NAME_COUNT)->pluck('name'),
        ];
    }
}
