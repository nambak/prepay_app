<?php

namespace App\Http\Controllers;

use App\Http\Requests\GroupRequest;
use App\Http\Resources\GroupInvitationResource;
use App\Http\Resources\GroupResource;
use App\Models\User;
use Illuminate\Container\Attributes\CurrentUser;
use Illuminate\Http\Resources\Json\AnonymousResourceCollection;

class GroupController extends Controller
{
    /**
     * 초대받은 그룹과 내 그룹
     *
     * @return array{invited: AnonymousResourceCollection, groups: AnonymousResourceCollection}
     */
    public function index(#[CurrentUser] User $user): array
    {
        return [
            'invited' => GroupInvitationResource::collection(
                $user->invitedGroups()->with('owner')->get(),
            ),
            'groups' => GroupResource::collection(
                $user->joinedGroups()->with('members')->get(),
            ),
        ];
    }

    /**
     * 그룹 만들기. 초대할 회원이 없어도 된다
     */
    public function store(GroupRequest $request, #[CurrentUser] User $user): GroupResource
    {
        $group = $user->createGroup($request->groupAttributes(), $request->inviteeIds());

        return new GroupResource($group->load('members'));
    }
}
