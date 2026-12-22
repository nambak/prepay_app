<?php

namespace App\Models;

use App\Enums\GroupColor;
use App\Enums\GroupRelation;
use Illuminate\Database\Eloquent\Attributes\Fillable;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\Relations\BelongsToMany;

/**
 * 포인트를 함께 쓰는 그룹. 만든 회원이 그룹장이고, 초대받은 회원은 수락해야 그룹원이 된다
 *
 * @property int $id
 * @property int $owner_id
 * @property string $name
 * @property GroupColor $color
 * @property GroupRelation $relation
 * @property string|null $relation_label
 */
#[Fillable(['name', 'color', 'relation', 'relation_label'])]
class Group extends Model
{
    /** 그룹 이름 글자 수 상한 */
    public const NAME_LENGTH = 20;

    /** 직접 입력한 관계 이름 글자 수 상한 */
    public const RELATION_LABEL_LENGTH = 10;

    /** 목록과 상세에 함께 주는 그룹원 이름 수 */
    public const MEMBER_NAME_COUNT = 4;

    protected function casts(): array
    {
        return [
            'color' => GroupColor::class,
            'relation' => GroupRelation::class,
        ];
    }

    /**
     * 그룹장
     *
     * @return BelongsTo<User, $this>
     */
    public function owner(): BelongsTo
    {
        return $this->belongsTo(User::class, 'owner_id');
    }

    /**
     * 그룹원과 초대 중인 회원 모두
     *
     * @return BelongsToMany<User, $this>
     */
    public function users(): BelongsToMany
    {
        return $this->belongsToMany(User::class, 'group_members')
            ->withPivot('joined_at')
            ->withTimestamps();
    }

    /**
     * 그룹원(초대를 수락한 회원과 그룹장). 그룹장이 맨 앞이고 그다음은 들어온 순서
     *
     * @return BelongsToMany<User, $this>
     */
    public function members(): BelongsToMany
    {
        return $this->users()
            ->wherePivotNotNull('joined_at')
            // 그룹장과 같은 시간에 들어온 그룹원이 있어도 그룹장이 앞에 오게 한다
            ->orderByRaw('users.id = (SELECT owner_id FROM groups WHERE id = group_members.group_id) DESC')
            ->orderByPivot('joined_at')
            ->orderBy('users.id');
    }

    /**
     * 초대 중인 회원. 초대한 순서
     *
     * @return BelongsToMany<User, $this>
     */
    public function invitees(): BelongsToMany
    {
        return $this->users()
            ->wherePivotNull('joined_at')
            ->orderByPivot('created_at')
            ->orderBy('users.id');
    }

    /**
     * 초대한다. 대상이 초대할 수 있는 회원인지는 GroupRequest가 먼저 확인한다
     *
     * @param  list<int>  $userIds
     */
    public function invite(array $userIds): void
    {
        $this->users()->attach($userIds);
    }

    /**
     * 초대를 수락한다. 초대 중이 아니면 false
     */
    public function accept(User $user): bool
    {
        return $this->invitees()->updateExistingPivot($user->id, ['joined_at' => now()]) > 0;
    }

    /**
     * 초대를 거절한다(초대를 지운다). 초대 중이 아니면 false. 이미 그룹원이면 지우지 않는다
     */
    public function decline(User $user): bool
    {
        return $this->invitees()->detach($user->id) > 0;
    }
}
