<?php

namespace App\Filament\Resources\Announcements;

use App\Filament\Resources\Announcements\Pages\ManageAnnouncements;
use App\Models\Announcement;
use App\Services\PushService;
use BackedEnum;
use Filament\Actions\DeleteAction;
use Filament\Actions\EditAction;
use Filament\Forms\Components\DateTimePicker;
use Filament\Forms\Components\Textarea;
use Filament\Forms\Components\TextInput;
use Filament\Resources\Resource;
use Filament\Schemas\Schema;
use Filament\Support\Icons\Heroicon;
use Filament\Tables\Columns\TextColumn;
use Filament\Tables\Table;
use UnitEnum;

class AnnouncementResource extends Resource
{
    protected static ?string $model = Announcement::class;

    protected static string|BackedEnum|null $navigationIcon = Heroicon::OutlinedMegaphone;

    protected static string|UnitEnum|null $navigationGroup = 'App';

    protected static ?int $navigationSort = 3;

    protected static ?string $navigationLabel = 'Push announcements';

    public static function form(Schema $schema): Schema
    {
        return $schema->components([
            TextInput::make('title_so')->label('Title (Somali)')->required()->maxLength(65),
            Textarea::make('body_so')->label('Message (Somali)')->required()->maxLength(240),
            DateTimePicker::make('send_at')->label('Send at')->helperText('Empty = send at the next run (every minute).'),
        ]);
    }

    public static function table(Table $table): Table
    {
        return $table
            ->defaultSort('created_at', 'desc')
            ->columns([
                TextColumn::make('title_so')->label('Title'),
                TextColumn::make('body_so')->label('Message')->limit(60),
                TextColumn::make('send_at')->dateTime()->placeholder('Now'),
                TextColumn::make('sent_at')->dateTime()->placeholder(fn () => app(PushService::class)->isReady() ? 'Not sent yet' : 'Waiting for Firebase setup'),
                TextColumn::make('sent_count')->label('Learners reached')->placeholder('-'),
            ])
            ->recordActions([EditAction::make(), DeleteAction::make()]);
    }

    public static function getPages(): array
    {
        return [
            'index' => ManageAnnouncements::route('/'),
        ];
    }
}
