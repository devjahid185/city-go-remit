<?php

namespace App\Helpers;

class EpsHash
{
    public static function generate(string $data, ?string $customKey = null): string
    {
        $key = utf8_encode((string) ($customKey ?? config('services.eps.hash_key')));
        $hmac = hash_hmac('sha512', $data, $key, true);
        return base64_encode($hmac);
    }
}

