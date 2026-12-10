<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Support\Facades\DB;

return new class extends Migration
{
    public function up(): void
    {
        DB::table('addon_settings')->updateOrInsert(
            ['key_name' => 'eps', 'settings_type' => 'payment_config'],
            [
                'key_name' => 'eps',
                'live_values' => json_encode([
                    'status' => 0,
                    'mode' => 'live',
                    'base_url' => config('services.eps.base_url'),
                    'hash_key' => config('services.eps.hash_key'),
                    'username' => config('services.eps.username'),
                    'password' => config('services.eps.password'),
                    'merchant_id' => config('services.eps.merchant_id'),
                    'store_id' => config('services.eps.store_id'),
                ]),
                'test_values' => json_encode([
                    'status' => 0,
                    'mode' => 'test',
                    'base_url' => config('services.eps.base_url'),
                    'hash_key' => config('services.eps.hash_key'),
                    'username' => config('services.eps.username'),
                    'password' => config('services.eps.password'),
                    'merchant_id' => config('services.eps.merchant_id'),
                    'store_id' => config('services.eps.store_id'),
                ]),
                'settings_type' => 'payment_config',
                'mode' => 'test',
                'is_active' => 0,
                'additional_data' => json_encode([
                    'gateway_title' => 'EPS',
                    'gateway_image' => null,
                ]),
                'updated_at' => now(),
                'created_at' => now(),
            ]
        );
    }

    public function down(): void
    {
        DB::table('addon_settings')
            ->where('key_name', 'eps')
            ->where('settings_type', 'payment_config')
            ->delete();
    }
};

