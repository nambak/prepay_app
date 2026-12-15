<?php

namespace App\Filament\Resources\StoreCategories;

use App\Enums\StoreKind;
use App\Enums\StoreSection;
use App\Filament\Resources\StoreCategories\Pages\ManageStoreCategories;
use App\Models\StoreCategory;
use BackedEnum;
use Filament\Actions\EditAction;
use Filament\Forms\Components\Select;
use Filament\Forms\Components\TextInput;
use Filament\Resources\Resource;
use Filament\Schemas\Schema;
use Filament\Support\Icons\Heroicon;
use Filament\Tables\Columns\TextColumn;
use Filament\Tables\Table;

/**
 * 업종: 추가·수정만 한다. 가게가 쓰는 업종은 DB가 지우지 못하게 막아서 삭제 버튼은 두지 않는다
 */
class StoreCategoryResource extends Resource
{
    protected static ?string $model = StoreCategory::class;

    protected static string|BackedEnum|null $navigationIcon = Heroicon::OutlinedTag;

    protected static ?string $modelLabel = '업종';

    protected static ?string $pluralModelLabel = '업종';

    protected static ?string $recordTitleAttribute = 'name';

    public static function form(Schema $schema): Schema
    {
        return $schema
            ->components([
                TextInput::make('name')
                    ->label('이름')
                    ->required()
                    ->maxLength(255)
                    ->unique(),
                Select::make('section')
                    ->label('구분')
                    ->options(StoreSection::class)
                    ->required(),
                Select::make('kind')
                    ->label('아이콘 묶음')
                    ->options(StoreKind::class)
                    ->required(),
            ]);
    }

    public static function table(Table $table): Table
    {
        return $table
            ->recordTitleAttribute('name')
            ->columns([
                TextColumn::make('name')
                    ->label('이름')
                    ->searchable(),
                TextColumn::make('section')
                    ->label('구분'),
                TextColumn::make('kind')
                    ->label('아이콘 묶음'),
            ])
            ->recordActions([
                EditAction::make(),
            ]);
    }

    public static function getPages(): array
    {
        return [
            'index' => ManageStoreCategories::route('/'),
        ];
    }
}
