<?php

namespace App\Enums;

use Filament\Support\Contracts\HasLabel;

/**
 * 가게찾기의 업종 구분. 앱의 StoreSection과 같은 값이다. 업종(StoreCategory)마다 하나를 고른다
 */
enum StoreSection: string implements HasLabel
{
    case Food = 'food';
    case Life = 'life';

    public function getLabel(): string
    {
        return match ($this) {
            self::Food => 'FOOD',
            self::Life => 'LIFE',
        };
    }
}
