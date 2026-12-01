<?php

namespace App\Models;

use App\Enums\StoreKind;
use Database\Factories\StoreFactory;
use Illuminate\Database\Eloquent\Attributes\Fillable;
use Illuminate\Database\Eloquent\Attributes\Scope;
use Illuminate\Database\Eloquent\Builder;
use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsToMany;
use Illuminate\Database\Eloquent\Relations\HasMany;

/**
 * 포인트를 쓰는 단위. 일반 가게 하나, 또는 프랜차이즈 브랜드 하나.
 * 프랜차이즈 지점은 지점 선택 화면(05-07)을 만들 때 따로 둔다.
 *
 * @property int $id
 * @property string $name
 * @property StoreKind $kind
 * @property string|null $address
 * @property string|null $phone
 */
#[Fillable(['name', 'kind', 'address', 'phone'])]
class Store extends Model
{
    /** @use HasFactory<StoreFactory> */
    use HasFactory;

    protected function casts(): array
    {
        return [
            'kind' => StoreKind::class,
        ];
    }

    /**
     * @return HasMany<ChargeProduct, $this>
     */
    public function chargeProducts(): HasMany
    {
        return $this->hasMany(ChargeProduct::class);
    }

    /**
     * 이 가게를 담은 저장 리스트(모든 회원의 것). 한 회원의 것만 다룰 때는 그 회원의 리스트로 거른다
     *
     * @return BelongsToMany<SavedList, $this>
     */
    public function savedLists(): BelongsToMany
    {
        return $this->belongsToMany(SavedList::class, 'saved_list_store')->withPivot('created_at');
    }

    /**
     * 이 회원이 저장한 가게만. 담은 내 리스트(savedLists, id 순)를 함께 불러오고,
     * 처음 담은 시각을 saved_at으로 더해 늦은 순(같으면 id 큰 순)으로 놓는다
     *
     * @param  Builder<Store>  $query
     */
    #[Scope]
    protected function savedBy(Builder $query, User $user): void
    {
        // 이 회원의 리스트만. 다른 회원이 같은 가게를 담은 줄은 보지 않는다
        $mine = fn ($lists) => $lists->where('saved_lists.user_id', $user->id);

        $query->whereHas('savedLists', $mine)
            ->with(['savedLists' => fn ($lists) => $mine($lists)->orderBy('saved_lists.id')])
            ->withMin(['savedLists as saved_at' => $mine], 'saved_list_store.created_at')
            ->orderByDesc('saved_at')
            ->orderByDesc('id');
    }

    /**
     * 충전 상품 중 가장 큰 할인율(%). 충전 상품이 없으면 null. chargeProducts를 함께 불러서 쓴다
     */
    public function maxDiscountRate(): ?int
    {
        return $this->chargeProducts->max(fn (ChargeProduct $product) => $product->discountRate());
    }
}
