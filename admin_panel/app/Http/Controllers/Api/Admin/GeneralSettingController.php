<?php

namespace App\Http\Controllers\Api\Admin;

use App\Http\Controllers\Controller;
use App\Models\AppSetting;
use App\Services\AppServiceSettings;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Storage;
use Illuminate\Validation\Rule;
use Illuminate\Validation\ValidationException;

class GeneralSettingController extends Controller
{
    public function show(): JsonResponse
    {
        return response()->json([
            'message' => 'General settings loaded successfully.',
            'settings' => $this->settings(),
        ]);
    }

    public function update(Request $request): JsonResponse
    {
        $data = $request->validate([
            'youtube_url' => ['nullable', 'url', 'max:500'],
            'telegram_url' => ['nullable', 'string', 'max:500'],
            'signup_video' => ['nullable', 'file', 'mimes:mp4,mov,m4v,webm', 'max:51200'],
            'remove_signup_video' => ['nullable', 'boolean'],
            'home_popup_enabled' => ['nullable', 'boolean'],
            'home_popup_title' => ['nullable', 'string', 'max:120'],
            'home_popup_body' => ['nullable', 'string', 'max:500'],
            'home_popup_button_text' => ['nullable', 'string', 'max:40'],
            'home_popup_image' => ['nullable', 'image', 'mimes:jpg,jpeg,png,webp', 'max:2048'],
            'remove_home_popup_image' => ['nullable', 'boolean'],
            'maintenance_mode' => ['nullable', 'boolean'],
            'payment_ssl_enabled' => ['nullable', 'boolean'],
            'payment_eps_enabled' => ['nullable', 'boolean'],
            'payment_default_gateway' => ['nullable', Rule::in(['ssl', 'eps'])],
            'payment_eps_init_url' => ['nullable', 'url', 'max:500'],
            'payment_eps_success_url' => ['nullable', 'url', 'max:500'],
            'payment_eps_fail_url' => ['nullable', 'url', 'max:500'],
            'payment_eps_cancel_url' => ['nullable', 'url', 'max:500'],
            'add_money_enabled' => ['nullable', 'boolean'],
            'add_money_min_amount' => ['nullable', 'numeric', 'min:0', 'max:999999999'],
            'add_money_max_amount' => ['nullable', 'numeric', 'min:0', 'max:999999999'],
            'mobile_recharge_enabled' => ['nullable', 'boolean'],
            'mobile_recharge_charge' => ['nullable', 'numeric', 'min:0', 'max:50000'],
            'mobile_recharge_min_amount' => ['nullable', 'numeric', 'min:0', 'max:999999999'],
            'mobile_recharge_max_amount' => ['nullable', 'numeric', 'min:0', 'max:999999999'],
            'bill_payment_enabled' => ['nullable', 'boolean'],
            'bill_payment_charge' => ['nullable', 'numeric', 'min:0', 'max:50000'],
            'bill_payment_min_amount' => ['nullable', 'numeric', 'min:0', 'max:999999999'],
            'bill_payment_max_amount' => ['nullable', 'numeric', 'min:0', 'max:999999999'],
            'bank_transfer_enabled' => ['nullable', 'boolean'],
            'bank_transfer_charge' => ['nullable', 'numeric', 'min:0', 'max:50000'],
            'bank_transfer_min_amount' => ['nullable', 'numeric', 'min:0', 'max:999999999'],
            'bank_transfer_max_amount' => ['nullable', 'numeric', 'min:0', 'max:999999999'],
            'wallet_withdrawal_enabled' => ['nullable', 'boolean'],
            'wallet_withdrawal_charge' => ['nullable', 'numeric', 'min:0', 'max:50000'],
            'wallet_withdrawal_min_amount' => ['nullable', 'numeric', 'min:0', 'max:999999999'],
            'wallet_withdrawal_max_amount' => ['nullable', 'numeric', 'min:0', 'max:999999999'],
        ]);

        AppSetting::put('youtube_url', $data['youtube_url'] ?? '');
        AppSetting::put('telegram_url', $data['telegram_url'] ?? '');
        AppSetting::put('home_popup_enabled', ! empty($data['home_popup_enabled']) ? '1' : '0');
        AppSetting::put('home_popup_title', $data['home_popup_title'] ?? '');
        AppSetting::put('home_popup_body', $data['home_popup_body'] ?? '');
        AppSetting::put('home_popup_button_text', $data['home_popup_button_text'] ?? 'Continue');
        AppSetting::put('maintenance_mode', ! empty($data['maintenance_mode']) ? '1' : '0');
        AppSetting::put('payment_ssl_enabled', ! empty($data['payment_ssl_enabled']) ? '1' : '0');
        AppSetting::put('payment_eps_enabled', ! empty($data['payment_eps_enabled']) ? '1' : '0');
        AppSetting::put('payment_default_gateway', $data['payment_default_gateway'] ?? 'ssl');
        AppSetting::put('payment_eps_init_url', $data['payment_eps_init_url'] ?? 'https://storegadget.online/epsnext/init');
        AppSetting::put('payment_eps_success_url', $data['payment_eps_success_url'] ?? 'https://storegadget.online/epsnext/success');
        AppSetting::put('payment_eps_fail_url', $data['payment_eps_fail_url'] ?? 'https://storegadget.online/epsnext/fail');
        AppSetting::put('payment_eps_cancel_url', $data['payment_eps_cancel_url'] ?? 'https://storegadget.online/epsnext/cancel');

        if (! empty($data['remove_home_popup_image'])) {
            $this->deleteCurrentPopupImage();
            AppSetting::put('home_popup_image_path', '');
            AppSetting::put('home_popup_image_updated_at', (string) time());
        }

        if ($request->hasFile('home_popup_image')) {
            $this->deleteCurrentPopupImage();
            $path = $request->file('home_popup_image')->store('home-popups', 'public');
            AppSetting::put('home_popup_image_path', $path);
            AppSetting::put('home_popup_image_updated_at', (string) time());
        }

        if (! empty($data['remove_signup_video'])) {
            $this->deleteCurrentSignupVideo();
            AppSetting::put('signup_video_path', '');
            AppSetting::put('signup_video_updated_at', (string) time());
        }

        if ($request->hasFile('signup_video')) {
            $this->deleteCurrentSignupVideo();
            $path = $request->file('signup_video')->store('signup-videos', 'public');
            AppSetting::put('signup_video_path', $path);
            AppSetting::put('signup_video_updated_at', (string) time());
        }

        foreach ([AppServiceSettings::ADD_MONEY, AppServiceSettings::MOBILE_RECHARGE, AppServiceSettings::BILL_PAYMENT, AppServiceSettings::BANK_TRANSFER, AppServiceSettings::WALLET_WITHDRAWAL] as $service) {
            $enabledKey = "{$service}_enabled";
            $chargeKey = "{$service}_charge";
            $minKey = "{$service}_min_amount";
            $maxKey = "{$service}_max_amount";
            $min = (float) ($data[$minKey] ?? AppSetting::float($minKey));
            $max = (float) ($data[$maxKey] ?? AppSetting::float($maxKey));

            if ($max > 0 && $min > $max) {
                throw ValidationException::withMessages([
                    $minKey => 'Minimum amount cannot be greater than maximum amount.',
                ]);
            }

            if (array_key_exists($enabledKey, $data)) {
                AppSetting::put($enabledKey, ! empty($data[$enabledKey]) ? '1' : '0');
            }

            if (array_key_exists($chargeKey, $data)) {
                AppSetting::put($chargeKey, $data[$chargeKey] ?? '0');
            }

            if (array_key_exists($minKey, $data)) {
                AppSetting::put($minKey, $data[$minKey] ?? '0');
            }

            if (array_key_exists($maxKey, $data)) {
                AppSetting::put($maxKey, $data[$maxKey] ?? '0');
            }
        }

        return response()->json([
            'message' => 'General settings updated successfully.',
            'settings' => $this->settings(),
        ]);
    }

    private function settings(): array
    {
        return [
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
            'maintenance_mode' => AppSetting::bool('maintenance_mode'),
            'payment_ssl_enabled' => AppSetting::bool('payment_ssl_enabled', true),
            'payment_eps_enabled' => AppSetting::bool('payment_eps_enabled'),
            'payment_default_gateway' => AppSetting::value('payment_default_gateway', 'ssl'),
            'payment_eps_init_url' => AppSetting::value('payment_eps_init_url', 'https://storegadget.online/epsnext/init'),
            'payment_eps_success_url' => AppSetting::value('payment_eps_success_url', 'https://storegadget.online/epsnext/success'),
            'payment_eps_fail_url' => AppSetting::value('payment_eps_fail_url', 'https://storegadget.online/epsnext/fail'),
            'payment_eps_cancel_url' => AppSetting::value('payment_eps_cancel_url', 'https://storegadget.online/epsnext/cancel'),
            'add_money_enabled' => AppSetting::bool('add_money_enabled', true),
            'add_money_min_amount' => AppSetting::float('add_money_min_amount', 10),
            'add_money_max_amount' => AppSetting::float('add_money_max_amount', 500000),
            'mobile_recharge_enabled' => AppSetting::bool('mobile_recharge_enabled', true),
            'mobile_recharge_charge' => AppSetting::float('mobile_recharge_charge'),
            'mobile_recharge_min_amount' => AppSetting::float('mobile_recharge_min_amount', 10),
            'mobile_recharge_max_amount' => AppSetting::float('mobile_recharge_max_amount', 50000),
            'bill_payment_enabled' => AppSetting::bool('bill_payment_enabled', true),
            'bill_payment_charge' => AppSetting::float('bill_payment_charge'),
            'bill_payment_min_amount' => AppSetting::float('bill_payment_min_amount', 10),
            'bill_payment_max_amount' => AppSetting::float('bill_payment_max_amount', 500000),
            'bank_transfer_enabled' => AppSetting::bool('bank_transfer_enabled', true),
            'bank_transfer_charge' => AppSetting::float('bank_transfer_charge'),
            'bank_transfer_min_amount' => AppSetting::float('bank_transfer_min_amount', 100),
            'bank_transfer_max_amount' => AppSetting::float('bank_transfer_max_amount', 500000),
            'wallet_withdrawal_enabled' => AppSetting::bool('wallet_withdrawal_enabled', true),
            'wallet_withdrawal_charge' => AppSetting::float('wallet_withdrawal_charge'),
            'wallet_withdrawal_min_amount' => AppSetting::float('wallet_withdrawal_min_amount', 50),
            'wallet_withdrawal_max_amount' => AppSetting::float('wallet_withdrawal_max_amount', 500000),
        ];
    }

    private function deleteCurrentPopupImage(): void
    {
        $path = AppSetting::value('home_popup_image_path');

        if ($path) {
            Storage::disk('public')->delete($path);
        }
    }

    private function deleteCurrentSignupVideo(): void
    {
        $path = AppSetting::value('signup_video_path');

        if ($path) {
            Storage::disk('public')->delete($path);
        }
    }
}
