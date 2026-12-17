<?php

namespace App\Models;

use App\Enums\StoreKind;
use App\Enums\StoreSection;
use Database\Factories\StoreCategoryFactory;
use Illuminate\Database\Eloquent\Attributes\Fillable;
use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;

/**
 * 업종(세부 업종 하나). 가게 줄에 보이는 이름(한식, 헤어 ...)과 앱이 그릴 아이콘 묶음, 가게찾기 구분(FOOD·LIFE)을 가진다
 *
 * @property int $id
 * @property string $name
 * @property StoreSection $section
 * @property StoreKind $kind
 */
#[Fillable(['name', 'kind', 'section'])]
class StoreCategory extends Model
{
    /** @use HasFactory<StoreCategoryFactory> */
    use HasFactory;

    protected function casts(): array
    {
        return [
            'kind' => StoreKind::class,
            'section' => StoreSection::class,
        ];
    }
}
