<?php

namespace App\Models;

// use Illuminate\Contracts\Auth\MustVerifyEmail;
use App\Enums\PointType;
use App\Enums\PointUseMethod;
use Carbon\CarbonImmutable;
use Database\Factories\UserFactory;
use Illuminate\Database\Eloquent\Attributes\Fillable;
use Illuminate\Database\Eloquent\Attributes\Hidden;
use Illuminate\Database\Eloquent\Factories\HasFactory;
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
     * 탈퇴: 회원 행은 남기고 개인정보만 비운다. 포인트 묶음(결제 기록)은 그대로 둔다.
     * 앱의 탈퇴(DELETE /api/user)와 관리자 웹의 '탈퇴 처리'가 함께 쓴다.
     */
    public function withdraw(): void
    {
        DB::transaction(function () {
            $this->tokens()->delete();
            $this->forceFill([
                'name' => null,
                'email' => null,
                'email_verified_at' => null,
                'password' => null,
                'remember_token' => null,
                'withdrawn_at' => now(),
            ])->save();
        });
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
