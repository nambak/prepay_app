<?php

namespace App\Http\Controllers;

use App\Http\Requests\UserSearchRequest;
use App\Http\Resources\FoundUserResource;
use App\Models\User;
use Illuminate\Container\Attributes\CurrentUser;
use Illuminate\Http\Resources\Json\AnonymousResourceCollection;

class UserSearchController extends Controller
{
    /**
     * 전화번호로 회원 찾기. 숫자 10~11자리면 전체 번호로, 4자리면 뒤 4자리와 이름으로 찾는다
     * 나와 탈퇴한 회원(번호가 비어 있음)은 나오지 않는다
     */
    public function __invoke(UserSearchRequest $request, #[CurrentUser] User $user): AnonymousResourceCollection
    {
        $found = User::whereKeyNot($user->id)
            ->searchByPhone($request->validated('phone'), name: $request->validated('name'))
            ->withExists(['groups as in_group' => fn ($groups) => $groups->whereKey($request->validated('group_id'))])
            ->orderBy('id')
            ->get();

        return FoundUserResource::collection($found);
    }
}
