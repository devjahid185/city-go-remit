<?php

namespace App\CPU;

use Carbon\Carbon;
use Milon\Barcode\DNS2D;
use Intervention\Image\Facades\Image;
use Illuminate\Support\Facades\Storage;

class ImageManager
{
    public static function attach_code_and_upload(string $dir, string $format, $image = null, $code)
    {
        if ($image != null) {
            $imageName = Carbon::now()->toDateString() . "-" . uniqid() . "." . $format;
            if (!Storage::disk('public')->exists($dir)) {
                Storage::disk('public')->makeDirectory($dir);
            }
            $barcode = new DNS2D();
            $barcode->setStorPath(public_path('barcodes'));
            $barcodeData = $code;
            $barcodeImage = $barcode->getBarcodePNG($barcodeData, 'QRCODE');
            
            $uploadedImage = Image::make(file_get_contents($image));
            $barcodeImage = Image::make($barcodeImage);
            $uploadedImage->insert($barcodeImage, 'bottom-right', 10, 10);
            
            $path = storage_path('app/public/'.$dir.'/'.$imageName);
            $uploadedImage->save($path);
        } else {
            $imageName = 'def.png';
        }

        return $imageName;
    }
    public static function upload(string $dir, string $format, $image = null)
    {
        if ($image != null) {
            $imageName = Carbon::now()->toDateString() . "-" . uniqid() . "." . $format;
            if (!Storage::disk('public')->exists($dir)) {
                Storage::disk('public')->makeDirectory($dir);
            }
            Storage::disk('public')->put($dir . $imageName, file_get_contents($image));
        } else {
            $imageName = 'def.png';
        }

        return $imageName;
    }

    public static function update(string $dir, $old_image, string $format, $image = null)
    {
        if (Storage::disk('public')->exists($dir . $old_image)) {
            Storage::disk('public')->delete($dir . $old_image);
        }
        $imageName = ImageManager::upload($dir, $format, $image);
        return $imageName;
    }

    public static function delete($full_path)
    {
        if (Storage::disk('public')->exists($full_path)) {
            Storage::disk('public')->delete($full_path);
        }

        return [
            'success' => 1,
            'message' => 'Removed successfully !'
        ];

    }
}
