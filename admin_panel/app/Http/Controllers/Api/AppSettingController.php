<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\AppSetting;
use App\Services\AppServiceSettings;
use Illuminate\Http\JsonResponse;
use Illuminate\Support\Facades\Storage;
use Symfony\Component\HttpFoundation\StreamedResponse;

class AppSettingController extends Controller
{
    public function show(AppServiceSettings $serviceSettings): JsonResponse
    {
        return response()->json([
            'message' => 'App settings loaded successfully.',
            'settings' => [
                'youtube_url' => AppSetting::value('youtube_url', ''),
                'telegram_url' => AppSetting::value('telegram_url', ''),
                'signup_video_url' => AppSetting::value('signup_video_path')
                    ? route('api.settings.signup-video', ['v' => AppSetting::value('signup_video_updated_at', time())])
                    : '',
                'home_popup_enabled' => AppSetting::bool('home_popup_enabled', true),
                'home_popup_title' => AppSetting::value('home_popup_title', 'Welcome to TrustRemit'),
                'home_popup_body' => AppSetting::value('home_popup_body', 'Manage payments, transfers and account services securely from one place.'),
                'home_popup_button_text' => AppSetting::value('home_popup_button_text', 'Continue'),
                'home_popup_image_url' => AppSetting::value('home_popup_image_path')
                    ? route('api.settings.home-popup-image', ['v' => AppSetting::value('home_popup_image_updated_at', time())])
                    : '',
                'payment_gateway' => [
                    'default_gateway' => AppSetting::value('payment_default_gateway', 'ssl'),
                    'ssl_enabled' => AppSetting::bool('payment_ssl_enabled', true),
                    'eps_enabled' => AppSetting::bool('payment_eps_enabled'),
                    'eps_init_url' => AppSetting::value('payment_eps_init_url', 'https://storegadget.online/epsnext/init'),
                    'eps_success_url' => AppSetting::value('payment_eps_success_url', 'https://storegadget.online/epsnext/success'),
                    'eps_fail_url' => AppSetting::value('payment_eps_fail_url', 'https://storegadget.online/epsnext/fail'),
                    'eps_cancel_url' => AppSetting::value('payment_eps_cancel_url', 'https://storegadget.online/epsnext/cancel'),
                ],
                ...$serviceSettings->publicSettings(),
            ],
        ]);
    }

    public function homePopupImage(): StreamedResponse|JsonResponse
    {
        $path = AppSetting::value('home_popup_image_path');

        if (! $path || ! Storage::disk('public')->exists($path)) {
            return response()->json(['message' => 'Popup image was not found.'], 404);
        }

        return Storage::disk('public')->response($path);
    }

    public function signupVideo(): StreamedResponse|JsonResponse
    {
        $path = AppSetting::value('signup_video_path');

        if (! $path || ! Storage::disk('public')->exists($path)) {
            return response()->json(['message' => 'Signup video was not found.'], 404);
        }

        return Storage::disk('public')->response($path);
    }
}
