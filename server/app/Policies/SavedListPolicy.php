<?php

namespace App\Policies;

use App\Models\SavedList;
use App\Models\User;
use Illuminate\Auth\Access\Response;

/**
 * 저장 리스트는 만든 회원만 다룬다. 남의 리스트는 있는지 드러내지 않게 404
 */
class SavedListPolicy
{
    public function update(User $user, SavedList $savedList): Response
    {
        return $savedList->user()->is($user)
            ? Response::allow()
            : Response::denyAsNotFound();
    }

    public function delete(User $user, SavedList $savedList): Response
    {
        return $this->update($user, $savedList);
    }
}
