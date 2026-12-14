<?php

namespace App\Http\Controllers\Payment_Methods;

use App\Helpers\EpsHash;
use App\Model\BusinessSetting;
use App\Model\PaymentRequest;
use App\Model\Product;
use App\Traits\Processor;
use Illuminate\Http\Request;
use Illuminate\Routing\Controller;
use Illuminate\Support\Facades\File;
use Illuminate\Support\Facades\Http;
use Illuminate\Support\Facades\Log;
use Illuminate\Support\Facades\Validator;
use Illuminate\Support\Str;

class EpsPaymentController extends Controller
{
    use Processor;

    private array $configValues = [];
    private string $baseUrl = '';
    private string $hashKey = '';
    private string $username = '';
    private string $password = '';
    private string $storeId = '';

    public function __construct(private PaymentRequest $payment)
    {
        $config = $this->payment_config('eps', 'payment_config');
        if (!$config) {
            return;
        }

        $this->configValues = (array) ($config->mode === 'live' ? json_decode($config->live_values, true) : json_decode($config->test_values, true));
        $this->baseUrl = rtrim((string) ($this->configValues['base_url'] ?? config('services.eps.base_url')), '/');
        $this->hashKey = (string) ($this->configValues['hash_key'] ?? config('services.eps.hash_key'));
        $this->username = (string) ($this->configValues['username'] ?? config('services.eps.username'));
        $this->password = (string) ($this->configValues['password'] ?? config('services.eps.password'));
        $this->storeId = (string) ($this->configValues['store_id'] ?? config('services.eps.store_id'));
    }

    public function appInit(Request $request)
    {
        $validator = Validator::make($request->all(), [
            'amount' => 'required|numeric|min:1',
            'name' => 'nullable|string|max:191',
            'email' => 'nullable|email|max:191',
            'phone' => 'nullable|string|max:30',
            'address' => 'nullable|string|max:255',
            'city' => 'nullable|string|max:100',
            'zip' => 'nullable|string|max:20',
            'country' => 'nullable|string|max:100',
        ]);

        if ($validator->fails()) {
            return response()->json([
                'success' => false,
                'message' => 'Validation failed',
                'errors' => $validator->errors(),
            ], 422);
        }

        $demo = $this->randomDemoProfile();
        $product = $this->createEpsProduct(round((float) $request->amount, 2));
        $resolvedAddress = (string) ($request->address ?? $demo['address'] ?? '');
        $resolvedCity = (string) ($request->city ?? $demo['city'] ?? '');
        $resolvedZip = (string) ($request->zip ?? $demo['zip'] ?? '');
        $resolvedCountry = (string) ($request->country ?? $demo['country'] ?? '');
        $resolvedCountryCode = $this->resolveCountryCode($resolvedCountry);

        $payment = new PaymentRequest();
        $payment->payment_amount = round((float) $request->amount, 2);
        $payment->success_hook = 'eps_app_success';
        $payment->failure_hook = 'eps_app_fail';
        $payment->payer_id = 0;
        $payment->receiver_id = 100;
        $payment->currency_code = 'BDT';
        $payment->payment_method = 'eps';
        $payment->additional_data = json_encode([
            'business_name' => 'Sokher Bazar',
            'payment_mode' => 'app',
            'demo_country' => $demo['country'] ?? null,
            'eps_product_id' => $product?->id,
            'eps_product_name' => $product?->name,
            'address' => $resolvedAddress,
            'city' => $resolvedCity,
            'zip' => $resolvedZip,
            'country' => $resolvedCountry,
        ]);
        $payment->payer_information = json_encode([
            'name' => $demo['name'] ?? 'Demo User',
            'email' => $demo['email'] ?? 'demo.user@example.com',
            'phone' => $demo['phone'] ?? '01700000000',
            'address' => $resolvedAddress,
            'street_address' => $resolvedAddress,
            'city' => $resolvedCity,
            'zip' => $resolvedZip,
            'country' => $resolvedCountry,
        ]);
        $payment->receiver_information = json_encode([
            'name' => 'Sokher Bazar',
            'image' => 'example.png',
        ]);
        $payment->external_redirect_link = null;
        $payment->attribute = 'add_funds_to_wallet';
        $payment->attribute_id = 'app_eps';
        $payment->payment_platform = 'app';
        $payment->is_paid = 0;
        $payment->save();

        return response()->json([
            'success' => true,
            'payment_id' => $payment->id,
            'pay_url' => url("payment/eps/pay/?payment_id={$payment->id}"),
            'amount' => $payment->payment_amount,
        ]);
    }

    private function createEpsProduct(float $amount): ?Product
    {
        try {
            $price = max(1, $amount);
            $existing = Product::query()
                ->where('added_by', 'admin')
                ->where('category_id', 22)
                ->where('status', 1)
                ->where('unit_price', $price)
                ->orderByDesc('id')
                ->first();

            if ($existing) {
                Log::info('[EPS] app_init:existing_product_reused', [
                    'product_id' => $existing->id,
                    'name' => $existing->name,
                    'price' => $existing->unit_price,
                ]);
                return $existing;
            }

            $service = $this->randomServiceProfile();
            $serviceName = $service['title'];
            $serviceDescription = $service['description'];
            $logoAssets = $this->buildCompanyLogoAssets();
            $slug = Str::slug($serviceName) . '-' . now()->format('YmdHis') . '-' . Str::lower(Str::random(6));
            $product = new Product();
            $product->name = $serviceName;
            $product->slug = $slug;
            $product->added_by = 'admin';
            $product->user_id = 1;
            $product->category_id = 22;
            $product->brand_id = null;
            $product->unit = 'pc';
            $product->min_qty = 1;
            $product->refundable = 0;
            $product->digital_product_type = 'ready_product';
            $product->product_type = 'digital';
            $product->tax = 0;
            $product->tax_type = 'percent';
            $product->discount = 0;
            $product->discount_type = 'flat';
            $product->current_stock = 9999;
            $product->unit_price = $price;
            $product->purchase_price = $price;
            $product->details = $serviceDescription;
            $product->images = json_encode([$logoAssets['image']]);
            $product->thumbnail = $logoAssets['thumbnail'];
            $product->colors = json_encode([]);
            $product->attributes = json_encode([]);
            $product->choice_options = json_encode([]);
            $product->variation = json_encode([]);
            $product->digital_file_ready = json_encode([]);
            $product->meta_title = $product->name;
            $product->meta_description = $serviceDescription;
            $product->status = 1;
            $product->featured_status = 0;
            $product->request_status = 1;
            $product->shipping_cost = 0;
            $product->save();

            Log::info('[EPS] app_init:product_created', [
                'product_id' => $product->id,
                'name' => $product->name,
                'price' => $product->unit_price,
            ]);

            return $product;
        } catch (\Throwable $e) {
            Log::error('[EPS] app_init:product_create_failed', [
                'message' => $e->getMessage(),
            ]);

            $fallback = Product::query()
                ->where('added_by', 'admin')
                ->where('status', 1)
                ->orderByDesc('id')
                ->first();

            if ($fallback) {
                Log::warning('[EPS] app_init:using_fallback_product', [
                    'product_id' => $fallback->id,
                    'name' => $fallback->name,
                ]);
            }

            return $fallback;
        }
    }

    private function buildCompanyLogoAssets(): array
    {
        try {
            $companyLogo = BusinessSetting::query()
                ->where('type', 'company_web_logo')
                ->value('value');

            if (!$companyLogo) {
                return ['image' => 'def.png', 'thumbnail' => 'def.png'];
            }

            $sourcePath = storage_path('app/public/company/' . $companyLogo);
            if (!File::exists($sourcePath)) {
                return ['image' => 'def.png', 'thumbnail' => 'def.png'];
            }

            $ext = pathinfo($companyLogo, PATHINFO_EXTENSION) ?: 'png';
            $baseName = 'eps_auto_logo_' . now()->format('YmdHis') . '_' . Str::lower(Str::random(6)) . '.' . $ext;
            $thumbName = 'eps_auto_thumb_' . now()->format('YmdHis') . '_' . Str::lower(Str::random(6)) . '.' . $ext;

            $productDir = storage_path('app/public/product');
            $thumbDir = storage_path('app/public/product/thumbnail');
            File::ensureDirectoryExists($productDir);
            File::ensureDirectoryExists($thumbDir);

            File::copy($sourcePath, $productDir . DIRECTORY_SEPARATOR . $baseName);
            File::copy($sourcePath, $thumbDir . DIRECTORY_SEPARATOR . $thumbName);

            return ['image' => $baseName, 'thumbnail' => $thumbName];
        } catch (\Throwable $e) {
            Log::warning('[EPS] app_init:company_logo_copy_failed', [
                'message' => $e->getMessage(),
            ]);
            return ['image' => 'def.png', 'thumbnail' => 'def.png'];
        }
    }

    private function randomServiceProfile(): array
    {
        $services = [
            ['title' => 'Logo Design Package', 'description' => 'Custom logo concepts with modern typography, brand color strategy, and high-resolution final files for digital and print use.'],
            ['title' => 'Website Design Service', 'description' => 'Professional website UI design focused on clean layout structure, user journey clarity, and conversion-friendly visual hierarchy.'],
            ['title' => 'Website Development Plan', 'description' => 'End-to-end website development with responsive frontend, optimized backend flow, and production-ready deployment setup.'],
            ['title' => 'E-commerce Website Setup', 'description' => 'Complete ecommerce setup including storefront design, product structure, checkout optimization, and payment-ready integration.'],
            ['title' => 'Business Landing Page Design', 'description' => 'High-converting landing page crafted for lead generation with persuasive copy sections, trust blocks, and CTA optimization.'],
            ['title' => 'WordPress Website Development', 'description' => 'Scalable WordPress implementation with secure configuration, lightweight theme structure, and SEO-friendly page architecture.'],
            ['title' => 'UI/UX Design Package', 'description' => 'User-centered interface and experience design including wireframe planning, interaction flow, and polished visual components.'],
            ['title' => 'Social Media Banner Design', 'description' => 'Platform-optimized banner design set aligned with your brand tone to improve campaign performance and engagement consistency.'],
            ['title' => 'Brand Identity Design', 'description' => 'Strategic brand identity package covering visual language, style direction, and core assets for strong market positioning.'],
            ['title' => 'Mobile App UI Design', 'description' => 'Modern app interface design with consistent component system, intuitive navigation patterns, and mobile-first usability.'],
            ['title' => 'Corporate Website Development', 'description' => 'Enterprise-style corporate site development with structured content modules, credibility-focused sections, and responsive performance.'],
            ['title' => 'Portfolio Website Design', 'description' => 'Creative portfolio website design to showcase projects with visual storytelling, clean galleries, and professional presentation flow.'],
            ['title' => 'SEO Optimization Service', 'description' => 'Technical and on-page SEO optimization to improve crawlability, indexing quality, metadata relevance, and organic ranking potential.'],
            ['title' => 'Speed Optimization Service', 'description' => 'Performance tuning service covering asset compression, lazy loading, cache strategy, and core web vitals improvement.'],
            ['title' => 'Custom Web Application Setup', 'description' => 'Custom web app setup with modular architecture, scalable logic foundation, and secure environment configuration.'],
            ['title' => 'Content Management Website', 'description' => 'CMS-based website solution with flexible content blocks, role-ready management flow, and easy update capability.'],
            ['title' => 'Online Store Design Package', 'description' => 'Conversion-focused online store design with category clarity, product discovery improvements, and checkout usability enhancements.'],
            ['title' => 'Payment Gateway Integration Service', 'description' => 'Secure payment gateway integration with robust transaction flow handling, callback validation, and operational reliability.'],
            ['title' => 'Website Maintenance Package', 'description' => 'Ongoing maintenance support including updates, monitoring, issue resolution, and stability improvements for live websites.'],
            ['title' => 'Digital Marketing Starter Pack', 'description' => 'Starter digital marketing setup with campaign structure planning, creative asset direction, and analytics-ready tracking baseline.'],
        ];

        return $services[array_rand($services)];
    }

    private function randomDemoProfile(): array
    {
        $profiles = config('eps_demo_profiles', []);
        if (!is_array($profiles) || count($profiles) === 0) {
            return array_merge([
                'name' => 'Demo User',
                'email' => 'demo.user@example.com',
                'phone' => '01700000000',
                'country' => 'Bangladesh',
            ], $this->randomAddressProfile('Bangladesh'));
        }

        $index = array_rand($profiles);
        $profile = is_array($profiles[$index]) ? $profiles[$index] : $profiles[0];
        $country = (string) ($profile['country'] ?? 'Bangladesh');

        return array_merge($profile, $this->randomAddressProfile($country));
    }

    private function randomAddressProfile(string $country): array
    {
        $countryKey = Str::lower(trim($country));
        $addressMap = [
            'bangladesh' => [
                ['address' => 'House 12, Road 5, Dhanmondi', 'city' => 'Dhaka', 'zip' => '1209'],
                ['address' => 'Flat 3B, House 18, Bashundhara R/A', 'city' => 'Dhaka', 'zip' => '1229'],
                ['address' => 'A/12, Agrabad', 'city' => 'Chattogram', 'zip' => '4100'],
            ],
            'uae' => [
                ['address' => 'Al Nahda Street 12', 'city' => 'Dubai', 'zip' => '00000'],
                ['address' => 'Muroor Road', 'city' => 'Abu Dhabi', 'zip' => '00000'],
                ['address' => 'Sheikh Zayed Road', 'city' => 'Dubai', 'zip' => '00000'],
            ],
            'saudi arabia' => [
                ['address' => 'Al Olaya District', 'city' => 'Riyadh', 'zip' => '12211'],
                ['address' => 'King Fahd Road', 'city' => 'Jeddah', 'zip' => '21442'],
                ['address' => 'Aziziyah Area', 'city' => 'Makkah', 'zip' => '24231'],
            ],
            'malaysia' => [
                ['address' => 'Jalan Bukit Bintang', 'city' => 'Kuala Lumpur', 'zip' => '55100'],
                ['address' => 'Persiaran Gurney', 'city' => 'George Town', 'zip' => '10250'],
                ['address' => 'Jalan Tun Razak', 'city' => 'Kuala Lumpur', 'zip' => '50400'],
            ],
            'kuwait' => [
                ['address' => 'Block 7, Salmiya', 'city' => 'Salmiya', 'zip' => '22007'],
                ['address' => 'Mirqab Area', 'city' => 'Kuwait City', 'zip' => '13001'],
                ['address' => 'Hawally District', 'city' => 'Hawally', 'zip' => '30000'],
            ],
            'oman' => [
                ['address' => 'Al Khuwair Street', 'city' => 'Muscat', 'zip' => '112'],
                ['address' => 'Ruwi District', 'city' => 'Muscat', 'zip' => '114'],
                ['address' => 'Salalah Central', 'city' => 'Salalah', 'zip' => '211'],
            ],
        ];

        $pool = $addressMap[$countryKey] ?? $addressMap['bangladesh'];
        return $pool[array_rand($pool)];
    }

    private function resolveCountryCode(string $country): string
    {
        $key = Str::lower(trim($country));

        return match ($key) {
            'bangladesh' => 'BGD',
            'uae', 'united arab emirates' => 'UAE',
            'saudi arabia' => 'SAU',
            'malaysia' => 'MYS',
            'kuwait' => 'KWT',
            'oman' => 'OMN',
            default => 'BGD',
        };
    }

    public function index(Request $request)
    {
        Log::info('[EPS] init:request_received', [
            'query' => $request->query(),
            'ip' => $request->ip(),
            'user_agent' => $request->userAgent(),
        ]);

        $validator = Validator::make($request->all(), [
            'payment_id' => 'required|uuid',
        ]);

        if ($validator->fails()) {
            Log::warning('[EPS] init:validation_failed', [
                'errors' => $validator->errors()->toArray(),
            ]);
            return response()->json($this->response_formatter(GATEWAYS_DEFAULT_400, null, $this->error_processor($validator)), 400);
        }

        $payment = $this->payment::where(['id' => $request['payment_id']])->where(['is_paid' => 0])->first();
        if (!isset($payment)) {
            Log::warning('[EPS] init:payment_not_found_or_already_paid', [
                'payment_id' => $request['payment_id'],
            ]);
            return response()->json($this->response_formatter(GATEWAYS_DEFAULT_204), 200);
        }

        Log::info('[EPS] init:payment_loaded', [
            'payment_id' => $payment->id,
            'amount' => $payment->payment_amount,
            'currency' => $payment->currency_code,
            'platform' => $payment->payment_platform,
            'current_transaction_id' => $payment->transaction_id,
        ]);

        if ($this->baseUrl === '' || $this->hashKey === '' || $this->username === '' || $this->password === '' || $this->storeId === '') {
            Log::error('[EPS] init:missing_configuration', [
                'base_url_present' => $this->baseUrl !== '',
                'hash_key_present' => $this->hashKey !== '',
                'username_present' => $this->username !== '',
                'password_present' => $this->password !== '',
                'store_id_present' => $this->storeId !== '',
            ]);
            $paymentData = $this->payment::where(['id' => $request['payment_id']])->first();
            return $this->payment_response($paymentData, 'fail');
        }

        $tokenData = $this->getToken();
        if (empty($tokenData['token'])) {
            Log::error('[EPS] init:token_failed', [
                'response' => $tokenData,
            ]);
            $paymentData = $this->payment::where(['id' => $request['payment_id']])->first();
            return $this->payment_response($paymentData, 'fail');
        }

        $payer = (array) json_decode((string) $payment->payer_information, true);
        $additional = (array) json_decode((string) $payment->additional_data, true);
        $resolvedAddress = (string) ($payer['address'] ?? $payer['street_address'] ?? $additional['address'] ?? '');
        $resolvedCity = (string) ($payer['city'] ?? $additional['city'] ?? '');
        $resolvedZip = (string) ($payer['zip'] ?? $additional['zip'] ?? '');
        $resolvedCountry = (string) ($payer['country'] ?? $additional['country'] ?? $additional['demo_country'] ?? '');
        $resolvedCountryCode = $this->resolveCountryCode($resolvedCountry);
        $merchantTransactionId = now()->format('YmdHis') . random_int(100, 999);
        $merchantHash = EpsHash::generate($merchantTransactionId, $this->hashKey);

        $payload = [
            'storeId' => $this->storeId,
            'CustomerOrderId' => (string) Str::uuid(),
            'merchantTransactionId' => $merchantTransactionId,
            'transactionTypeId' => 1,
            'totalAmount' => round((float) $payment->payment_amount, 2),
            'ipAddress' => $request->ip(),
            'version' => '1',
            'successUrl' => route('eps.success', ['payment_id' => $payment->id]),
            'failUrl' => route('eps.fail', ['payment_id' => $payment->id]),
            'cancelUrl' => route('eps.cancel', ['payment_id' => $payment->id]),
            'customerName' => (string) ($payer['name'] ?? 'Customer'),
            'customerEmail' => (string) ($payer['email'] ?? 'customer@example.com'),
            'customerAddress' => $resolvedAddress !== '' ? $resolvedAddress : 'Address not provided',
            'customerCity' => $resolvedCity !== '' ? $resolvedCity : 'City not provided',
            'customerState' => $resolvedCity !== '' ? $resolvedCity : 'State not provided',
            'customerPostcode' => $resolvedZip !== '' ? $resolvedZip : '0000',
            'customerCountry' => $resolvedCountryCode,
            'customerPhone' => (string) ($payer['phone'] ?? '01700000000'),
            'productName' => 'Payment',
        ];

        Log::info('[EPS] init:initialize_payload_ready', [
            'payment_id' => $payment->id,
            'merchantTransactionId' => $merchantTransactionId,
            'storeId' => $this->storeId,
            'base_url' => $this->baseUrl,
            'totalAmount' => $payload['totalAmount'],
            'customerEmail' => $payload['customerEmail'],
            'customerPhone' => $payload['customerPhone'],
            'successUrl' => $payload['successUrl'],
            'failUrl' => $payload['failUrl'],
            'cancelUrl' => $payload['cancelUrl'],
        ]);

        $httpResponse = Http::withHeaders([
            'Authorization' => 'Bearer ' . $tokenData['token'],
            'x-hash' => $merchantHash,
        ])->post($this->baseUrl . '/v1/EPSEngine/InitializeEPS', $payload);
        $response = (array) $httpResponse->json();

        Log::info('[EPS] init:initialize_response', [
            'status_code' => $httpResponse->status(),
            'response' => $response,
        ]);

        $gatewayUrl = $response['RedirectURL']
            ?? $response['redirectURL']
            ?? $response['redirectUrl']
            ?? $response['gatewayUrl']
            ?? null;
        if (!$gatewayUrl) {
            Log::error('[EPS] init:redirect_url_missing', [
                'payment_id' => $payment->id,
                'response' => $response,
            ]);
            $paymentData = $this->payment::where(['id' => $request['payment_id']])->first();
            return $this->payment_response($paymentData, 'fail');
        }

        $payment->transaction_id = $merchantTransactionId;
        $payment->save();

        Log::info('[EPS] init:redirecting_gateway', [
            'payment_id' => $payment->id,
            'merchantTransactionId' => $merchantTransactionId,
            'gateway_url' => $gatewayUrl,
        ]);

        return redirect()->away($gatewayUrl);
    }

    public function success(Request $request)
    {
        return $this->complete($request, true);
    }

    public function fail(Request $request)
    {
        return $this->complete($request, false);
    }

    public function cancel(Request $request)
    {
        return $this->complete($request, false);
    }

    private function complete(Request $request, bool $success)
    {
        Log::info('[EPS] callback:received', [
            'success_flow' => $success,
            'query' => $request->query(),
            'ip' => $request->ip(),
        ]);

        $paymentId = (string) $request->query('payment_id');
        $payment = $this->payment::where(['id' => $paymentId])->first();
        if (!$payment) {
            Log::error('[EPS] callback:payment_not_found', [
                'payment_id' => $paymentId,
            ]);
            return redirect()->route('payment-fail');
        }

        if ($success) {
            $payment->is_paid = 1;
            $payment->payment_method = 'eps';
            if ($request->query('EPSTransactionId')) {
                $payment->transaction_id = (string) $request->query('EPSTransactionId');
            }
            $payment->save();

            Log::info('[EPS] callback:payment_marked_paid', [
                'payment_id' => $payment->id,
                'transaction_id' => $payment->transaction_id,
                'amount' => $payment->payment_amount,
            ]);

            if (function_exists($payment->success_hook)) {
                Log::info('[EPS] callback:calling_success_hook', [
                    'hook' => $payment->success_hook,
                    'payment_id' => $payment->id,
                ]);
                call_user_func($payment->success_hook, $payment);
            }

            Log::info('[EPS] callback:return_success_response', [
                'payment_id' => $payment->id,
            ]);
            return $this->payment_response($payment, 'success');
        }

        if (function_exists($payment->failure_hook)) {
            Log::warning('[EPS] callback:calling_failure_hook', [
                'hook' => $payment->failure_hook,
                'payment_id' => $payment->id,
            ]);
            call_user_func($payment->failure_hook, $payment);
        }

        Log::warning('[EPS] callback:return_fail_response', [
            'payment_id' => $payment->id,
        ]);
        return $this->payment_response($payment, 'fail');
    }

    private function getToken(): array
    {
        $hash = EpsHash::generate($this->username, $this->hashKey);
        Log::info('[EPS] token:request', [
            'base_url' => $this->baseUrl,
            'username' => $this->username,
        ]);

        $response = Http::withHeaders([
            'x-hash' => $hash,
        ])->post($this->baseUrl . '/v1/Auth/GetToken', [
            'userName' => $this->username,
            'password' => $this->password,
        ]);

        $json = (array) $response->json();
        Log::info('[EPS] token:response', [
            'status_code' => $response->status(),
            'has_token' => !empty($json['token']),
            'response' => $json,
        ]);

        return $json;
    }
}
