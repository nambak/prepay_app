<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Attributes\Fillable;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\Relations\BelongsToMany;

/**
 * 회원이 가게를 나눠 담는 저장 리스트. 회원마다 기본 리스트가 하나 있고, 기본 리스트는 지울 수 없다
 *
 * @property int $id
 * @property int $user_id
 * @property string $name
 * @property bool $is_default
 */
#[Fillable(['name', 'is_default'])]
class SavedList extends Model
{
    public const DEFAULT_NAME = '기본 리스트';

    /** 리스트 이름 글자 수 상한 */
    public const NAME_LENGTH = 15;

    /** 회원마다 리스트 개수 상한(기본 리스트 포함) */
    public const LIST_COUNT = 20;

    /** 새로 만든 리스트라도 DB 기본값과 같은 값을 갖게 한다(만든 직후 응답에 null이 나가지 않게) */
    protected $attributes = ['is_default' => false];

    protected function casts(): array
    {
        return ['is_default' => 'boolean'];
    }

    /**
     * @return BelongsTo<User, $this>
     */
    public function user(): BelongsTo
    {
        return $this->belongsTo(User::class);
    }

    /**
     * @return BelongsToMany<Store, $this>
     */
    public function stores(): BelongsToMany
    {
        return $this->belongsToMany(Store::class, 'saved_list_store');
    }
}
