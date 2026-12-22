<?php

namespace App\Filament\Support;

use App\Support\WebpImage;
use Filament\Forms\Components\FileUpload;
use Livewire\Features\SupportFileUploads\TemporaryUploadedFile;

/**
 * An image field that resizes the picture and saves it as WebP.
 */
class ImageUpload
{
    public static function make(string $name, string $directory): FileUpload
    {
        return FileUpload::make($name)
            ->image()
            ->disk('public')
            ->directory($directory)
            ->maxSize(5 * 1024)
            ->saveUploadedFileUsing(fn (TemporaryUploadedFile $file) => WebpImage::store($file, $directory));
    }
}
