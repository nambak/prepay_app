<?php

namespace App\Filament\Resources\PointUses\Widgets;

use App\Filament\Resources\PointUses\Pages\ManagePointUses;
use Filament\Widgets\Concerns\InteractsWithPageTable;
use Filament\Widgets\StatsOverviewWidget;
use Filament\Widgets\StatsOverviewWidget\Stat;

/**
 * 차감 내역 위의 합계 카드. 표에서 거른 날과 가게를 그대로 따른다
 */
class PointUseStats extends StatsOverviewWidget
{
    use InteractsWithPageTable;

    protected function getTablePage(): string
    {
        return ManagePointUses::class;
    }

    protected function getStats(): array
    {
        $query = $this->getPageTableQuery();

        return [
            Stat::make('차감 합계', number_format((int) $query->sum('amount')).'P'),
            Stat::make('건수', number_format($query->count()).'건'),
        ];
    }
}
