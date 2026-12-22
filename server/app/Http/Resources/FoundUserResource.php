<?php

namespace App\Http\Resources;

use App\Models\User;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

/**
 * 전화번호로 찾은 회원. 아직 그룹원이 아니라서 이름과 번호를 가려서 준다
 *
 * @mixin User
 */
class FoundUserResource extends JsonResource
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
            'name' => $this->maskedName(),
            'phone' => $this->formattedPhone(masked: true),
            // 그룹을 알려 주고 찾았을 때만. 이미 그룹원이거나 초대 중이면 false
            // in_group은 찾을 때 withExists로 더한 값이라 getAttribute로 읽는다
            'invitable' => $this->when($request->filled('group_id'), fn () => ! $this->getAttribute('in_group')),
        ];
    }
}
