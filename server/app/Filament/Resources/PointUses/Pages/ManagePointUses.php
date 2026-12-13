<?php

namespace App\Filament\Resources\PointUses\Pages;

use App\Filament\Resources\PointUses\PointUseResource;
use App\Filament\Resources\PointUses\Widgets\PointUseStats;
use Filament\Pages\Concerns\ExposesTableToWidgets;
use Filament\Resources\Pages\ManageRecords;

class ManagePointUses extends ManageRecords
{
    use ExposesTableToWidgets;

    protected static string $resource = PointUseResource::class;

    protected function getHeaderWidgets(): array
    {
        return [
            PointUseStats::class,
        ];
    }
}
