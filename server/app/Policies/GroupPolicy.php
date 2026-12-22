<?php

namespace App\Policies;

use App\Models\Group;
use App\Models\User;

/**
 * 그룹은 그룹원만 보고, 초대는 그룹장만 한다. 초대 중인 회원은 아직 그룹원이 아니다
 */
class GroupPolicy
{
    public function view(User $user, Group $group): bool
    {
        return $group->members()->whereKey($user->id)->exists();
    }

    public function invite(User $user, Group $group): bool
    {
        return $group->owner()->is($user);
    }
}
