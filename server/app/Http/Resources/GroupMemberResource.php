<?php

namespace App\Http\Resources;

use App\Models\Group;
use App\Models\User;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

/**
 * 그룹원 목록의 한 줄. 그룹원끼리는 이름과 번호를 그대로 보고, 초대 중인 회원은 가려서 본다
 * 그룹을 거쳐 조회한 회원($group->members, $group->invitees)만 변환할 수 있다
 *
 * @mixin User
 */
class GroupMemberResource extends JsonResource
{
    /**
     * Transform the resource into an array.
     *
     * @return array<string, mixed>
     */
    public function toArray(Request $request): array
    {
        $group = $request->route('group');
        $joined = $this->resource->getRelation('pivot')->getAttribute('joined_at') !== null;

        return [
            'id' => $this->id,
            'name' => $joined ? $this->name : $this->maskedName(),
            'phone' => $this->formattedPhone(masked: ! $joined),
            'is_owner' => $group instanceof Group && $this->id === $group->owner_id,
            'is_me' => $this->id === $request->user()->id,
            'joined' => $joined,
        ];
    }
}
