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
        ];
    }
}
