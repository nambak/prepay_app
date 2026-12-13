<?php

namespace App\Filament\Resources\PointUses;

use App\Filament\Resources\PointUses\Pages\ManagePointUses;
use App\Models\PointUse;
use BackedEnum;
use Filament\Forms\Components\DatePicker;
use Filament\Resources\Resource;
use Filament\Support\Icons\Heroicon;
use Filament\Tables\Columns\TextColumn;
use Filament\Tables\Filters\Filter;
use Filament\Tables\Filters\SelectFilter;
use Filament\Tables\Table;
use Illuminate\Database\Eloquent\Builder;
use Illuminate\Support\Carbon;

/**
 * 차감 내역: 조회만 한다. 가게용 앱이 생기기 전까지 손님이 쓴 포인트가 제대로 쌓이는지 여기서 확인한다
 */
class PointUseResource extends Resource
{
    protected static ?string $model = PointUse::class;

    protected static string|BackedEnum|null $navigationIcon = Heroicon::OutlinedReceiptRefund;

    protected static ?string $modelLabel = '차감 내역';

    protected static ?string $pluralModelLabel = '차감 내역';

    /**
     * 종류별로 쓴 포인트는 이용 내역 API와 같은 스코프로 읽는다
     *
     * @return Builder<PointUse>
     */
    public static function getEloquentQuery(): Builder
    {
        return PointUse::query()->withAmountsByType();
    }

    public static function table(Table $table): Table
    {
        return $table
            ->columns([
                TextColumn::make('created_at')
                    ->label('시간')
                    ->dateTime('H:i'),
                TextColumn::make('user.name')
                    ->label('손님')
                    ->placeholder('탈퇴한 회원'),
                TextColumn::make('store.name')
                    ->label('가게'),
                TextColumn::make('amount')
                    ->label('쓴 포인트')
                    ->numeric()
                    ->suffix('P'),
                TextColumn::make('service_amount')
                    ->label('서비스포인트')
                    ->default(0)
                    ->numeric()
                    ->suffix('P'),
                TextColumn::make('charge_amount')
                    ->label('충전포인트')
                    ->default(0)
                    ->numeric()
                    ->suffix('P'),
                TextColumn::make('method')
                    ->label('방식'),
            ])
            ->defaultSort('created_at', 'desc')
            ->filters([
                // 하루의 처음과 끝은 서버 시간대(Asia/Seoul) 기준이다
                Filter::make('date')
                    ->schema([
                        DatePicker::make('date')
                            ->label('날짜')
                            ->default(now()),
                    ])
                    ->query(fn (Builder $query, array $data) => $query->when(
                        $data['date'] ?? null,
                        fn (Builder $query, string $date) => $query->whereBetween('created_at', [
                            Carbon::parse($date)->startOfDay(),
                            Carbon::parse($date)->endOfDay(),
                        ]),
                    )),
                SelectFilter::make('store')
                    ->label('가게')
                    ->relationship('store', 'name')
                    ->searchable()
                    ->preload(),
            ]);
    }

    public static function getPages(): array
    {
        return [
            'index' => ManagePointUses::route('/'),
        ];
    }
}
