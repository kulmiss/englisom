<?php

namespace App\Filament\Resources\ShopItems;

use App\Filament\Resources\ShopItems\Pages\ManageShopItems;
use App\Filament\Support\ImageUpload;
use App\Models\Purchase;
use App\Models\ShopItem;
use BackedEnum;
use Filament\Actions\DeleteAction;
use Filament\Actions\EditAction;
use Filament\Forms\Components\TextInput;
use Filament\Forms\Components\Toggle;
use Filament\Resources\Resource;
use Filament\Schemas\Schema;
use Filament\Support\Icons\Heroicon;
use Filament\Tables\Columns\IconColumn;
use Filament\Tables\Columns\TextColumn;
use Filament\Tables\Table;
use UnitEnum;

class ShopItemResource extends Resource
{
    protected static ?string $model = ShopItem::class;

    protected static string|BackedEnum|null $navigationIcon = Heroicon::OutlinedShoppingBag;

    protected static string|UnitEnum|null $navigationGroup = 'Motivation';

    protected static ?int $navigationSort = 2;

    protected static ?string $modelLabel = 'shop item';

    public static function form(Schema $schema): Schema
    {
        return $schema->components([
            TextInput::make('key')->required()->unique(ignoreRecord: true)
                ->helperText('The app knows: streak_freeze, streak_repair, hearts_refill.'),
            TextInput::make('title_so')->label('Title (Somali)')->required(),
            TextInput::make('description_so')->label('Description (Somali)')->columnSpanFull(),
            TextInput::make('price_points')->label('Price (points)')->integer()->minValue(0)->required(),
            ImageUpload::make('icon_path', 'shop')->label('Icon'),
            Toggle::make('is_active')->label('For sale')->default(true),
        ]);
    }

    public static function table(Table $table): Table
    {
        return $table
            ->reorderable('sort_order')
            ->defaultSort('sort_order')
            ->columns([
                TextColumn::make('title_so')->label('Item'),
                TextColumn::make('key'),
                TextColumn::make('price_points')->label('Price')->suffix(' pts'),
                IconColumn::make('is_active')->label('For sale')->boolean(),
            ])
            ->recordActions([
                EditAction::make(),
                // Deleting would also delete who bought it. Turn off "For sale" instead.
                DeleteAction::make()->hidden(fn (ShopItem $record) => Purchase::where('shop_item_id', $record->id)->exists()),
            ]);
    }

    public static function getPages(): array
    {
        return [
            'index' => ManageShopItems::route('/'),
        ];
    }
}
