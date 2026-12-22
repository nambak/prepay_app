<?php

namespace App\Http\Resources;

use App\Models\Group;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

/**
 * 초대받은 그룹, 수락하기 전이라 그룹원은 알려 주지 않고, 초대한 사람(그룹장) 이름만 준다
 *
 * @mixin Group
 */
class GroupInvitationResource extends JsonResource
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
            'inviter_name' => $this->owner->name,
        ];
    }
}
