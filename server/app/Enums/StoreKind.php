<?php

namespace App\Enums;

use Filament\Support\Contracts\HasLabel;

/**
 * 앱이 그릴 업종 아이콘 묶음. 앱의 StoreKind와 같은 값이다. 업종(StoreCategory)마다 하나를 고른다
 */
enum StoreKind: string implements HasLabel
{
    case Cafe = 'cafe';
    case Food = 'food';
    case Bakery = 'bakery';
    case Beauty = 'beauty';
    case Shop = 'shop';

    public function getLabel(): string
    {
        return match ($this) {
            self::Cafe => '카페',
            self::Food => '음식점',
            self::Bakery => '베이커리',
            self::Beauty => '뷰티',
            self::Shop => '일반 가게',
        };
    }
}
