<?php

namespace App\Models;

// use Illuminate\Contracts\Auth\MustVerifyEmail;
use App\Enums\PointType;
use App\Enums\PointUseMethod;
use Carbon\CarbonImmutable;
use Database\Factories\UserFactory;
use Illuminate\Database\Eloquent\Attributes\Fillable;
use Illuminate\Database\Eloquent\Attributes\Hidden;
use Illuminate\Database\Eloquent\Attributes\Scope;
use Illuminate\Database\Eloquent\Builder;
use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Relations\BelongsToMany;
use Illuminate\Database\Eloquent\Relations\HasMany;
use Illuminate\Foundation\Auth\User as Authenticatable;
use Illuminate\Notifications\Notifiable;
use Illuminate\Support\Carbon;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Str;
use Illuminate\Validation\ValidationException;
use Laravel\Sanctum\HasApiTokens;

/**
 * @property int $id
 * @property string|null $name
 * @property string|null $email
 * @property Carbon|null $email_verified_at
 * @property string|null $password
 * @property string|null $phone
 * @property string|null $remember_token
 * @property Carbon|null $created_at
 * @property Carbon|null $updated_at
 * @property Carbon|null $withdrawn_at
 */
#[Fillable(['name', 'email', 'password'])]
#[Hidden(['password', 'remember_token'])]
class User extends Authenticatable
{
    /** @use HasFactory<UserFactory> */
    use HasApiTokens, HasFactory, Notifiable;

    /**
     * Get the attributes that should be cast.
     *
     * @return array<string, string>
     */
    protected function casts(): array
    {
        return [
            'email_verified_at' => 'datetime',
            'password' => 'hashed',
            'withdrawn_at' => 'datetime',
        ];
    }

    /**
     * @return HasMany<PointLot, $this>
     */
    public function pointLots(): HasMany
    {
        return $this->hasMany(PointLot::class);
    }

    /**
     * @return HasMany<PointUse, $this>
     */
    public function pointUses(): HasMany
    {
        return $this->hasMany(PointUse::class);
    }

    /**
     * @return HasMany<SavedList, $this>
     */
    public function savedLists(): HasMany
    {
        return $this->hasMany(SavedList::class);
    }

    /**
     * 내가 그룹원이거나 초대받은 그룹
     *
     * @return BelongsToMany<Group, $this>
     */
    public function groups(): BelongsToMany
    {
        return $this->belongsToMany(Group::class, 'group_members')
            ->withPivot('joined_at')
            ->withTimestamps();
    }

    /**
     * 내가 그룹원인 그룹. 최근에 만든 그룹이 위
     *
     * @return BelongsToMany<Group, $this>
     */
    public function joinedGroups(): BelongsToMany
    {
        return $this->groups()
            ->wherePivotNotNull('joined_at')
            ->orderByDesc('groups.id');
    }

    /**
     * 초대받고 아직 수락하지 않은 그룹. 최근에 초대받은 그룹이 위
     *
     * @return BelongsToMany<Group, $this>
     */
    public function invitedGroups(): BelongsToMany
    {
        return $this->groups()
            ->wherePivotNull('joined_at')
            ->orderByPivot('created_at', 'desc')
            ->orderByDesc('groups.id');
    }

    /**
     * 그룹을 만든다. 만든 회원이 그룹장이자 첫 그룹원이고, 초대한 회원은 수락하기 전까지 초대 중이다
     *
     * @param  array{name: string, color: string, relation: string, relation_label?: string|null}  $attributes
     * @param  list<int>  $inviteeIds
     */
    public function createGroup(array $attributes, array $inviteeIds = []): Group
    {
        return DB::transaction(function () use ($attributes, $inviteeIds) {
            $group = (new Group)->forceFill([...$attributes, 'owner_id' => $this->id]);
            $group->save();
            $group->users()->attach($this->id, ['joined_at' => now()]);
            $group->invite($inviteeIds);

            return $group;
        });
    }

    /**
     * 기본 리스트. 없으면 만든다
     */
    public function defaultSavedList(): SavedList
    {
        return $this->savedLists()->firstOrCreate(
            ['is_default' => true], ['name' => SavedList::DEFAULT_NAME]
        );
    }

    /**
     * 가게를 담을 내 리스트를 통째로 정한다. 빈 배열이면 저장을 취소한다
     * 이미 저장한 가게를 새 리스트에 담으면 처음 담은 시각을 이어받아서, 리스트를 옮겨도 저장 시각이 바뀌지 않는다
     *
     * @param  list<int>  $listIds  이 회원의 리스트 id
     * @return CarbonImmutable|null 저장 시각. 저장을 취소하면 null
     */
    public function saveStore(Store $store, array $listIds): ?CarbonImmutable
    {
        return DB::transaction(function () use ($store, $listIds) {
            // 이 회원의 리스트에 담긴 내역만. 다른 회원이 이 가게를 담은 내역은 건드리지 않는다
            $mine = $store->savedLists()->wherePivotIn('saved_list_id', $this->savedLists()->select('id'));

            $first = $mine->min('saved_list_store.created_at');
            $savedAt = $first === null ? now() : CarbonImmutable::parse($first);

            $mine->syncWithPivotValues($listIds, ['created_at' => $savedAt]);

            return $listIds === [] ? null : $savedAt;
        });
    }

    public function usePoints(Store $store, int $amount, PointUseMethod $method = PointUseMethod::Customer): PointUse
    {
        return DB::transaction(function () use ($store, $amount, $method) {
            $lots = $this->pointLots()
                ->where('store_id', $store->id)
                ->usable()
                ->orderByRaw('case when type = ? then 0 else 1 end', [PointType::Service->value])
                ->orderBy('expires_on')
                ->orderBy('id')
                ->get();

            $tooMuch = ValidationException::withMessages(['amount' => '쓸 수 있는 포인트 보다 많아요.']);

            if ($amount > $lots->sum('balance')) {
                throw $tooMuch;
            }

            $use = $this->pointUses()->create([
                'store_id' => $store->id,
                'method' => $method,
                'amount' => $amount,
            ]);

            $left = $amount;
            foreach ($lots as $lot) {
                $take = min($lot->balance, $left);

                // 읽은 뒤에 다른 요청이 먼저 뺐으면 줄이지 않는다.
                $taken = PointLot::whereKey($lot->id)
                    ->where('balance', '>=', $take)
                    ->decrement('balance', $take);

                if ($taken === 0) {
                    throw $tooMuch;
                }

                $use->lots()->attach($lot->id, ['amount' => $take]);
                $left -= $take;

                if ($left === 0) {
                    break;
                }
            }

            return $use;
        });
    }

    /**
     * 리스트 만들기. 기본 리스트를 먼저 만들어 두고 개수를 센다(기본 리스트도 개수에 포함)
     */
    public function createSavedList(string $name): SavedList
    {
        // 기본 리스트를 여기서 처음 만들었으면 이름 검증 때는 없던 리스트라서, 같은 이름을 한 번 더 확인한다
        if ($this->defaultSavedList()->name === $name) {
            throw ValidationException::withMessages(['name' => '같은 이름의 리스트가 있어요.']);
        }
        if ($this->savedLists()->count() >= SavedList::LIST_COUNT) {
            throw ValidationException::withMessages([
                'name' => '리스트는 '.SavedList::LIST_COUNT.'개까지 만들 수 있어요.',
            ]);
        }

        return $this->savedLists()->create(['name' => $name]);
    }

    /**
     * 리스트 지우기. 이 리스트에만 있던 가게는 기본 리스트로 옮겨서 저장이 풀리지 않게 한다
     */
    public function deleteSavedList(SavedList $list): void
    {
        if ($list->is_default) {
            throw ValidationException::withMessages(['list' => '기본 리스트는 지울 수 없어요.']);
        }

        DB::transaction(function () use ($list) {
            // 내 다른 리스트에도 담긴 가게. 다른 회원이 담은 내역은 보지 않는다
            $inOtherLists = Store::whereHas('savedLists', fn ($lists) => $lists
                ->whereBelongsTo($this)
                ->whereKeyNot($list->id)
            )->select('id');

            // 나머지 내역은 기본 리스트로 바꾼다. 같은 내역이라 담은 시각은 그대로 남는다
            $list->stores()->newPivotQuery()
                ->whereNotIn('store_id', $inOtherLists)
                ->update(['saved_list_id' => $this->defaultSavedList()->id]);

            $list->delete();
        });
    }

    /**
     * 탈퇴: 회원 행은 남기고 개인정보는 비우고 저장 리스트는 지운다. 포인트 묶음(결제 기록)은 그대로 둔다
     * 앱의 탈퇴(DELETE /api/user)와 관리자 웹의 '탈퇴 처리'가 함께 쓴다
     * 그룹에서는 빠지고, 그룹장이던 그룹은 통째로 지운다
     */
    public function withdraw(): void
    {
        DB::transaction(function () {
            $this->tokens()->delete();
            $this->savedLists()->delete();
            Group::whereBelongsTo($this, 'owner')->delete();
            $this->groups()->detach();
            $this->forceFill([
                'name' => null,
                'email' => null,
                'email_verified_at' => null,
                'password' => null,
                'phone' => null,
                'remember_token' => null,
                'withdrawn_at' => now(),
            ])->save();
        });
    }

    /**
     * 전화번호로 찾기. 4자리면 뒤 4자리와 이름이 같은 회원, 아니면 전체 번호가 같은 회원
     *
     * @param  Builder<User>  $query
     */
    #[Scope]
    protected function searchByPhone(Builder $query, string $phone, ?string $name = null): void
    {
        $query->when(
            strlen($phone) === 4,
            // 끝자리 찾기는 인덱스를 타지 못한다. 회원이 늘면 뒤 4자리 컬럼을 따로 둔다
            fn ($users) => $users->where('phone', 'like', '%'.$phone)->where('name', $name),
            fn ($users) => $users->where('phone', $phone),
        );
    }

    /**
     * 회원마다 그 그룹의 그룹원이거나 초대 중인지를 in_group에 담는다
     *
     * @param  Builder<User>  $query
     */
    #[Scope]
    protected function withInGroup(Builder $query, ?int $groupId): void
    {
        $query->withExists(['groups as in_group' => fn ($groups) => $groups->whereKey($groupId)]);
    }

    /**
     * 그룹원이 아닌 사람에게 보여 주는 이름. 첫 글자와 끝 글자만 남긴다(김*나, 남**수).
     * 두 글자는 김*, 한글자는 *
     */
    public function maskedName(): string
    {
        $length = Str::length($this->name ?? '');

        return Str::mask(
            $this->name ?? '',
            '*',
            min(1, $length - 1),
            max(1, $length - 2)
        );
    }

    /**
     * 010-1234-5678처럼 줄표를 넣은 번호. $masked면 가운데를 가린다(010-****-5678)
     */
    public function formattedPhone(bool $masked = false): ?string
    {
        $pattern = '/^(\d{3})(\d+)(\d{4})$/';
        $replaced = $masked ? '$1-****-$3' : '$1-$2-$3';

        return $this->phone === null
            ? null
            : preg_replace($pattern, $replaced, $this->phone);
    }

    /**
     * Get the user's initials
     */
    public function initials(): string
    {
        $initials = Str::initials($this->name, true);

        return Str::length($initials) > 1
            ? Str::substr($initials, 0, 1).Str::substr($initials, -1)
            : $initials;
    }
}
