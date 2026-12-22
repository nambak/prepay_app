<?php

namespace App\Http\Controllers;

use App\Http\Requests\GroupRequest;
use App\Http\Resources\GroupInvitationResource;
use App\Http\Resources\GroupMemberResource;
use App\Http\Resources\GroupResource;
use App\Models\Group;
use App\Models\User;
use Illuminate\Container\Attributes\CurrentUser;
use Illuminate\Http\Resources\Json\AnonymousResourceCollection;
use Illuminate\Http\Response;
use Illuminate\Routing\Attributes\Controllers\Authorize;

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

    #[Authorize('view', 'group')]
    public function show(Group $group): GroupResource
    {
        return new GroupResource($group->load('members'));
    }

    /**
     * 그룹원 목록. 그룹원 다음에 초대 중인 회원이 온다
     *
     * @return array{members: AnonymousResourceCollection}
     */
    #[Authorize('view', 'group')]
    public function members(Group $group): array
    {
        return ['members' => GroupMemberResource::collection([...$group->members, ...$group->invitees])];
    }

    /**
     * 그룹장이 회원을 초대한다
     */
    #[Authorize('invite', 'group')]
    public function invite(GroupRequest $request, Group $group): Response
    {
        $group->invite($request->inviteeIds());

        return response()->noContent();
    }

    /**
     * 초대 수락. 초대 중이 아니면 404
     */
    public function accept(Group $group, #[CurrentUser] User $user): Response
    {
        abort_unless($group->accept($user), 404);

        return response()->noContent();
    }

    /**
     * 초대 거절. 초대 중이 아니면 404
     */
    public function decline(Group $group, #[CurrentUser] User $user): Response
    {
        abort_unless($group->decline($user), 404);

        return response()->noContent();
    }
}
