<?php

namespace App\Support;

use Illuminate\Http\UploadedFile;
use Illuminate\Support\Facades\Storage;
use Illuminate\Support\Str;
use Intervention\Image\Drivers\Gd\Driver;
use Intervention\Image\Encoders\WebpEncoder;
use Intervention\Image\ImageManager;

/**
 * Makes uploaded images small: max 800 px wide or high, saved as WebP.
 * Small images keep the app fast on low-end phones.
 */
class WebpImage
{
    public const MAX_SIZE = 800;

    public const QUALITY = 80;

    /** Save the upload as WebP on the public disk and return its path. */
    public static function store(UploadedFile $file, string $directory): string
    {
        $webp = ImageManager::usingDriver(Driver::class)
            ->decodePath($file->getRealPath())
            ->scaleDown(self::MAX_SIZE, self::MAX_SIZE)
            ->encode(new WebpEncoder(quality: self::QUALITY, strip: true));

        $path = trim($directory, '/').'/'.Str::uuid().'.webp';
        Storage::disk('public')->put($path, $webp->toString());

        return $path;
    }
}
