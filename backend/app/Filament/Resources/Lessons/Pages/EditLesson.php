<?php

namespace App\Filament\Resources\Lessons\Pages;

use App\Filament\Resources\Lessons\LessonResource;
use Filament\Actions\Action;
use Filament\Actions\DeleteAction;
use Filament\Resources\Pages\EditRecord;
use Filament\Support\Icons\Heroicon;

class EditLesson extends EditRecord
{
    protected static string $resource = LessonResource::class;

    protected function getHeaderActions(): array
    {
        return [
            Action::make('preview')
                ->label('Phone preview')
                ->icon(Heroicon::OutlinedDevicePhoneMobile)
                ->color('gray')
                ->modalHeading('Lesson preview')
                ->modalContent(fn () => view('filament.lesson-preview', ['lesson' => $this->record]))
                ->modalSubmitAction(false)
                ->modalCancelActionLabel('Close')
                ->modalWidth('md'),
            DeleteAction::make(),
        ];
    }
}
