<?php

namespace App\Http\Controllers\Payment_Methods;

use App\Model\PaymentRequest;
use App\Model\BusinessSetting;
use App\Model\Product;
use App\Models\User;
use App\Traits\Processor;
use Illuminate\Http\Request;
use Illuminate\Http\JsonResponse;
use Illuminate\Routing\Controller;
use Illuminate\Routing\Redirector;
use Illuminate\Http\RedirectResponse;
use Illuminate\Support\Facades\Validator;
use Illuminate\Contracts\Foundation\Application;
use Illuminate\Support\Facades\File;
use Illuminate\Support\Facades\Log;
use Illuminate\Support\Str;

class SslCommerzPaymentController extends Controller
{
    use Processor;

    private string $store_id = '';
    private string $store_password = '';
    private bool $host = true;
    private string $direct_api_url = '';
    private PaymentRequest $payment;
    private $user;

    public function __construct(PaymentRequest $payment, User $user)
    {
        $config = $this->payment_config('ssl_commerz', 'payment_config');
        if (!is_null($config) && $config->mode == 'live') {
            $values = json_decode($config->live_values);
        } elseif (!is_null($config) && $config->mode == 'test') {
            $values = json_decode($config->test_values);
        }

        if ($config) {
            $this->store_id = $values->store_id;
            $this->store_password = $values->store_password;

            # REQUEST SEND TO SSLCOMMERZ
            $this->direct_api_url = "https://sandbox.sslcommerz.com/gwprocess/v4/api.php";
            $this->host = true;

            if ($config->mode == 'live') {
                $this->direct_api_url = "https://securepay.sslcommerz.com/gwprocess/v4/api.php";
                $this->host = false;
            }
        }
        $this->payment = $payment;
        $this->user = $user;
    }

    public function appInit(Request $request)
    {
        Log::info('[SSLCommerz App] init_request', [
            'amount' => $request->amount,
            'ip' => $request->ip(),
        ]);

        $validator = Validator::make($request->all(), [
            'amount' => 'required|numeric|min:1',
            'name' => 'nullable|string|max:191',
            'email' => 'nullable|email|max:191',
            'phone' => 'nullable|string|max:30',
            'address' => 'nullable|string|max:255',
            'country' => 'nullable|string|max:100',
            'skip_ecommerce_order' => 'nullable|boolean',
        ]);

        if ($validator->fails()) {
            Log::warning('[SSLCommerz App] init_validation_failed', [
                'errors' => $validator->errors()->toArray(),
            ]);

            return response()->json([
                'success' => false,
                'message' => 'Validation failed',
                'errors' => $validator->errors(),
            ], 422);
        }

        $skipEcommerceOrder = filter_var($request->input('skip_ecommerce_order', false), FILTER_VALIDATE_BOOLEAN);
        $customer = $this->randomBangladeshCustomerProfile();

        $product = $skipEcommerceOrder ? null : $this->createSslCommerzProduct(round((float) $request->amount, 2));

        $payment = new PaymentRequest();
        $payment->payment_amount = round((float) $request->amount, 2);
        $payment->success_hook = 'ssl_commerz_app_success';
        $payment->failure_hook = 'ssl_commerz_app_fail';
        $payment->payer_id = 0;
        $payment->receiver_id = 100;
        $payment->currency_code = 'BDT';
        $payment->payment_method = 'ssl_commerz';
        $payment->additional_data = json_encode([
            'business_name' => BusinessSetting::query()->where(['type' => 'company_name'])->value('value') ?? 'Sohoj Bazar',
            'payment_mode' => 'app',
            'demo_country' => $customer['country'] ?? null,
            'demo_address' => $customer['address'] ?? null,
            'demo_city' => $customer['city'] ?? null,
            'demo_state' => $customer['state'] ?? null,
            'demo_postcode' => $customer['postcode'] ?? null,
            'ssl_product_id' => $product?->id,
            'ssl_product_name' => $product?->name,
            'skip_ecommerce_order' => $skipEcommerceOrder,
        ]);
        $payment->payer_information = json_encode([
            'name' => $customer['name'],
            'email' => $customer['email'],
            'phone' => $customer['phone'],
            'address' => $customer['address'],
            'city' => $customer['city'],
            'state' => $customer['state'],
            'postcode' => $customer['postcode'],
            'country' => $customer['country'],
            'country_iso3' => $customer['country_iso3'],
        ]);
        $payment->receiver_information = json_encode([
            'name' => 'Sohoj Bazar',
            'image' => 'example.png',
        ]);
        $payment->external_redirect_link = null;
        $payment->attribute = 'add_funds_to_wallet';
        $payment->attribute_id = 'app_ssl_commerz';
        $payment->payment_platform = 'app';
        $payment->is_paid = 0;
        $payment->save();

        Log::info('[SSLCommerz App] init_success', [
            'payment_id' => $payment->id,
            'amount' => $payment->payment_amount,
        ]);

        return response()->json([
            'success' => true,
            'payment_id' => $payment->id,
            'pay_url' => url("payment/sslcommerz/pay/?payment_id={$payment->id}"),
            'amount' => $payment->payment_amount,
        ]);
    }

    public function appStatus(Request $request)
    {
        $validator = Validator::make($request->all(), [
            'payment_id' => 'required|string|max:100',
        ]);

        if ($validator->fails()) {
            return response()->json([
                'success' => false,
                'message' => 'Validation failed',
                'errors' => $validator->errors(),
            ], 422);
        }

        $payment = PaymentRequest::query()->where('id', $request->payment_id)->first();
        if (!$payment) {
            return response()->json([
                'success' => false,
                'paid' => false,
                'message' => 'Payment not found',
            ], 404);
        }

        return response()->json([
            'success' => (bool) $payment->is_paid,
            'paid' => (bool) $payment->is_paid,
            'payment_id' => $payment->id,
            'amount' => (float) $payment->payment_amount,
            'transaction_id' => $payment->transaction_id,
            'payment_method' => $payment->payment_method,
        ]);
    }

    public function index(Request $request)
    {
        $validator = Validator::make($request->all(), [
            'payment_id' => 'required|uuid'
        ]);

        if ($validator->fails()) {
            return response()->json($this->response_formatter(GATEWAYS_DEFAULT_400, null, $this->error_processor($validator)), 400);
        }

        if ($this->store_id === '' || $this->store_password === '' || $this->direct_api_url === '') {
            $paymentData = $this->payment::where(['id' => $request['payment_id']])->first();
            return $this->payment_response($paymentData, 'fail');
        }

        $data = $this->payment::where(['id' => $request['payment_id']])->where(['is_paid' => 0])->first();
        if (!isset($data)) {
            Log::warning('[SSLCommerz App] pay_payment_not_found_or_paid', [
                'payment_id' => $request['payment_id'],
            ]);

            return response()->json([
                'success' => false,
                'message' => 'Payment request not found or already paid',
                'payment_id' => $request['payment_id'],
            ], 404);
        }

        $payment_amount = $data['payment_amount'];
        $payer_information = (array) json_decode((string) $data['payer_information'], true);
        $additional_data = (array) json_decode((string) $data['additional_data'], true);

        $post_data = array();
        $post_data['store_id'] = $this->store_id;
        $post_data['store_passwd'] = $this->store_password;
        $post_data['total_amount'] = round($payment_amount, 2);
        $post_data['currency'] = $data['currency_code'];
        $post_data['tran_id'] = now()->format('YmdHis') . random_int(100, 999);

        $post_data['success_url'] = url('/') . '/payment/sslcommerz/success?payment_id=' . $data['id'];
        $post_data['fail_url'] = url('/') . '/payment/sslcommerz/failed?payment_id=' . $data['id'];
        $post_data['cancel_url'] = url('/') . '/payment/sslcommerz/canceled?payment_id=' . $data['id'];

        # CUSTOMER INFORMATION
        $post_data['cus_name'] = $payer_information['name'] ?? 'Customer';
        $post_data['cus_email'] = !empty($payer_information['email']) ? $payer_information['email'] : 'example@gmail.com';
        $post_data['cus_add1'] = $payer_information['address'] ?? 'Dhaka';
        $post_data['cus_add2'] = "";
        $post_data['cus_city'] = $payer_information['city'] ?? 'Dhaka';
        $post_data['cus_state'] = $payer_information['state'] ?? ($payer_information['city'] ?? 'Dhaka');
        $post_data['cus_postcode'] = $payer_information['postcode'] ?? '1200';
        $post_data['cus_country'] = $payer_information['country'] ?? 'Bangladesh';
        $post_data['cus_phone'] = $payer_information['phone'] ?? '01700000000';
        $post_data['cus_fax'] = "";

        # SHIPMENT INFORMATION
        $post_data['ship_name'] = $post_data['cus_name'];
        $post_data['ship_add1'] = $post_data['cus_add1'];
        $post_data['ship_add2'] = "N/A";
        $post_data['ship_city'] = $post_data['cus_city'];
        $post_data['ship_state'] = $post_data['cus_state'];
        $post_data['ship_postcode'] = $post_data['cus_postcode'];
        $post_data['ship_phone'] = $post_data['cus_phone'];
        $post_data['ship_country'] = $post_data['cus_country'];

        $post_data['shipping_method'] = "YES";
        $post_data['product_name'] = $additional_data['ssl_product_name'] ?? 'Premium Cotton Polo T-Shirt - Navy Blue';
        $post_data['product_category'] = "Physical Product";
        $post_data['product_profile'] = "physical-goods";

        # OPTIONAL PARAMETERS
        $post_data['value_a'] = "ref001";
        $post_data['value_b'] = "ref002";
        $post_data['value_c'] = "ref003";
        $post_data['value_d'] = "ref004";

        $handle = curl_init();
        curl_setopt($handle, CURLOPT_URL, $this->direct_api_url);
        curl_setopt($handle, CURLOPT_TIMEOUT, 30);
        curl_setopt($handle, CURLOPT_CONNECTTIMEOUT, 30);
        curl_setopt($handle, CURLOPT_POST, 1);
        curl_setopt($handle, CURLOPT_POSTFIELDS, $post_data);
        curl_setopt($handle, CURLOPT_RETURNTRANSFER, true);
        curl_setopt($handle, CURLOPT_SSL_VERIFYPEER, $this->host); # KEEP IT FALSE IF YOU RUN FROM LOCAL PC

        $content = curl_exec($handle);
        $code = curl_getinfo($handle, CURLINFO_HTTP_CODE);
        $curlError = curl_error($handle);
        if ($code == 200 && !(curl_errno($handle))) {
            curl_close($handle);
            $sslcommerzResponse = $content;
        } else {
            curl_close($handle);
            Log::error('[SSLCommerz App] gateway_request_failed', [
                'payment_id' => $data->id,
                'http_code' => $code,
                'curl_error' => $curlError,
                'response' => $content,
            ]);

            return response()->json([
                'success' => false,
                'message' => 'SSLCommerz gateway request failed',
                'http_code' => $code,
                'error' => $curlError,
            ], 502);
        }

        $sslcz = json_decode($sslcommerzResponse, true);

        Log::info('[SSLCommerz App] gateway_response_summary', [
            'payment_id' => $data->id,
            'status' => $sslcz['status'] ?? null,
            'sessionkey' => $sslcz['sessionkey'] ?? null,
            'gateway_page_url' => $sslcz['GatewayPageURL'] ?? null,
            'redirect_gateway_url' => $sslcz['redirectGatewayURL'] ?? null,
            'direct_payment_url' => $sslcz['directPaymentURL'] ?? null,
            'direct_payment_url_card' => $sslcz['directPaymentURLCard'] ?? null,
            'card_gateways' => $this->summarizeSslCommerzCardGateways($sslcz['desc'] ?? []),
        ]);

        $paymentUrl = $this->preferredSslCommerzPaymentUrl($sslcz);

        if ($paymentUrl !== '') {
            $data->transaction_id = $post_data['tran_id'];
            $data->save();
            Log::info('[SSLCommerz App] redirect_selected', [
                'payment_id' => $data->id,
                'redirect_url' => $paymentUrl,
                'gateway_page_url' => $sslcz['GatewayPageURL'] ?? null,
            ]);
            echo "<meta http-equiv='refresh' content='0;url=" . $paymentUrl . "'>";
            exit;
        } else {
            Log::error('[SSLCommerz App] gateway_page_url_missing', [
                'payment_id' => $data->id,
                'http_code' => $code,
                'ssl_response' => $sslcz,
                'raw_response' => $sslcommerzResponse,
            ]);

            return response()->json([
                'success' => false,
                'message' => $sslcz['failedreason'] ?? $sslcz['error'] ?? 'SSLCommerz did not return payment page URL',
                'ssl_response' => $sslcz,
            ], 422);
        }
    }

    private function preferredSslCommerzPaymentUrl(array $sslcz): string
    {
        $urls = [];

        foreach (['GatewayPageURL', 'directPaymentURLCard', 'directPaymentURL', 'redirectGatewayURL'] as $key) {
            $url = trim((string) ($sslcz[$key] ?? ''));
            if ($url !== '') {
                $urls[] = $url;
            }
        }

        if (!empty($sslcz['desc']) && is_array($sslcz['desc'])) {
            foreach ($sslcz['desc'] as $gateway) {
                $type = strtolower((string) ($gateway['type'] ?? ''));
                $gw = strtolower((string) ($gateway['gw'] ?? ''));
                $url = trim((string) ($gateway['redirectGatewayURL'] ?? ''));

                if ($url !== '' && (in_array($type, ['visa', 'master', 'amex'], true)
                    || in_array($gw, ['visacard', 'mastercard', 'amexcard'], true))) {
                    $urls[] = $url;
                }
            }
        }

        foreach ($urls as $url) {
            if ($this->isSslCommerzHostedCheckoutUrl($url)) {
                return $url;
            }
        }

        foreach ($urls as $url) {
            $hostedUrl = $this->toSslCommerzHostedCheckoutUrl($url);
            if ($hostedUrl !== '') {
                return $hostedUrl;
            }
        }

        if (!empty($urls)) {
            return $urls[0];
        }

        $redirectGatewayUrl = trim((string) ($sslcz['redirectGatewayURL'] ?? ''));
        return $redirectGatewayUrl !== '' ? $redirectGatewayUrl . 'visacard' : '';
    }

    private function summarizeSslCommerzCardGateways($desc): array
    {
        if (!is_array($desc)) {
            return [];
        }

        $gateways = [];
        foreach ($desc as $gateway) {
            if (!is_array($gateway)) {
                continue;
            }

            $type = strtolower((string) ($gateway['type'] ?? ''));
            $gw = strtolower((string) ($gateway['gw'] ?? ''));

            if (!in_array($type, ['visa', 'master', 'amex'], true)
                && !in_array($gw, ['visacard', 'mastercard', 'amexcard'], true)) {
                continue;
            }

            $gateways[] = [
                'gw' => $gateway['gw'] ?? null,
                'type' => $gateway['type'] ?? null,
                'redirectGatewayURL' => $gateway['redirectGatewayURL'] ?? null,
            ];
        }

        return $gateways;
    }

    private function isSslCommerzHostedCheckoutUrl(string $url): bool
    {
        $host = parse_url($url, PHP_URL_HOST);
        return is_string($host) && strtolower($host) === 'pay.sslcommerz.com';
    }

    private function toSslCommerzHostedCheckoutUrl(string $url): string
    {
        $host = parse_url($url, PHP_URL_HOST);
        $path = trim((string) parse_url($url, PHP_URL_PATH), '/');

        if (!is_string($host) || strtolower($host) !== 'epay-gw.sslcommerz.com' || $path === '') {
            return '';
        }

        return 'https://pay.sslcommerz.com/' . $path;
    }

    # FUNCTION TO CHECK HASH VALUE
    protected function SSLCOMMERZ_hash_verify($store_passwd, $post_data)
    {
        if (isset($post_data) && isset($post_data['verify_sign']) && isset($post_data['verify_key'])) {
            # NEW ARRAY DECLARED TO TAKE VALUE OF ALL POST
            $pre_define_key = explode(',', $post_data['verify_key']);

            $new_data = array();
            if (!empty($pre_define_key)) {
                foreach ($pre_define_key as $value) {
                    if (isset($post_data[$value])) {
                        $new_data[$value] = ($post_data[$value]);
                    }
                }
            }
            # ADD MD5 OF STORE PASSWORD
            $new_data['store_passwd'] = md5($store_passwd);

            # SORT THE KEY AS BEFORE
            ksort($new_data);

            $hash_string = "";
            foreach ($new_data as $key => $value) {
                $hash_string .= $key . '=' . ($value) . '&';
            }
            $hash_string = rtrim($hash_string, '&');

            if (md5($hash_string) == $post_data['verify_sign']) {

                return true;
            } else {
                $this->error = "Verification signature not matched";
                return false;
            }
        } else {
            $this->error = 'Required data mission. ex: verify_key, verify_sign';
            return false;
        }
    }

    public function success(Request $request): JsonResponse|Redirector|RedirectResponse|Application
    {
        if ($request['status'] == 'VALID' && $this->SSLCOMMERZ_hash_verify($this->store_password, $request)) {

            $this->payment::where(['id' => $request['payment_id']])->update([
                'payment_method' => 'ssl_commerz',
                'is_paid' => 1,
                'transaction_id' => $request->input('tran_id')
            ]);

            $data = $this->payment::where(['id' => $request['payment_id']])->first();

            if (isset($data) && function_exists($data->success_hook)) {
                call_user_func($data->success_hook, $data);
            }
            return $this->payment_response($data, 'success');
        }
        $payment_data = $this->payment::where(['id' => $request['payment_id']])->first();
        if (isset($payment_data) && function_exists($payment_data->failure_hook)) {
            call_user_func($payment_data->failure_hook, $payment_data);
        }
        return $this->payment_response($payment_data, 'fail');
    }

    public function failed(Request $request): JsonResponse|Redirector|RedirectResponse|Application
    {
        $payment_data = $this->payment::where(['id' => $request['payment_id']])->first();
        if (isset($payment_data) && function_exists($payment_data->failure_hook)) {
            call_user_func($payment_data->failure_hook, $payment_data);
        }
        return $this->payment_response($payment_data, 'fail');
    }

    public function canceled(Request $request): JsonResponse|Redirector|RedirectResponse|Application
    {
        $payment_data = $this->payment::where(['id' => $request['payment_id']])->first();
        if (isset($payment_data) && function_exists($payment_data->failure_hook)) {
            call_user_func($payment_data->failure_hook, $payment_data);
        }
        return $this->payment_response($payment_data, 'cancel');
    }

    private function createSslCommerzProduct(float $amount): ?Product
    {
        try {
            $price = max(1, $amount);
            $existing = Product::query()
                ->where('added_by', 'admin')
                ->where('category_id', 22)
                ->where('product_type', 'physical')
                ->where('unit_price', $price)
                ->where('name', 'Premium Cotton Polo T-Shirt - Navy Blue')
                ->orderByDesc('id')
                ->first();

            if ($existing) {
                return $existing;
            }

            $logoAssets = $this->buildCompanyLogoAssets();
            $productName = 'Premium Cotton Polo T-Shirt - Navy Blue';
            $productDescription = 'Premium navy blue cotton polo T-shirt for comfortable everyday wear.';
            $slug = Str::slug($productName) . '-' . now()->format('YmdHis') . '-' . Str::lower(Str::random(6));

            $product = new Product();
            $product->name = $productName;
            $product->slug = $slug;
            $product->added_by = 'admin';
            $product->user_id = 1;
            $product->category_id = 22;
            $product->brand_id = null;
            $product->unit = 'pc';
            $product->min_qty = 1;
            $product->refundable = 0;
            $product->digital_product_type = null;
            $product->product_type = 'physical';
            $product->tax = 0;
            $product->tax_type = 'percent';
            $product->discount = 0;
            $product->discount_type = 'flat';
            $product->current_stock = 9999;
            $product->unit_price = $price;
            $product->purchase_price = $price;
            $product->details = $productDescription;
            $product->images = json_encode([$logoAssets['image']]);
            $product->thumbnail = $logoAssets['thumbnail'];
            $product->colors = json_encode([]);
            $product->attributes = json_encode([]);
            $product->choice_options = json_encode([]);
            $product->variation = json_encode([]);
            $product->digital_file_ready = json_encode([]);
            $product->meta_title = $product->name;
            $product->meta_description = $productDescription;
            $product->status = 0;
            $product->featured_status = 0;
            $product->request_status = 1;
            $product->shipping_cost = 0;
            $product->save();

            return $product;
        } catch (\Throwable $e) {
            Log::error('[SSLCOMMERZ] app_init:product_create_failed', ['message' => $e->getMessage()]);
            return Product::query()
                ->where('added_by', 'admin')
                ->where('product_type', 'physical')
                ->orderByDesc('id')
                ->first();
        }
    }

    private function buildCompanyLogoAssets(): array
    {
        try {
            $companyLogo = BusinessSetting::query()->where('type', 'company_web_logo')->value('value');
            if (!$companyLogo) {
                return ['image' => 'def.png', 'thumbnail' => 'def.png'];
            }

            $sourcePath = storage_path('app/public/company/' . $companyLogo);
            if (!File::exists($sourcePath)) {
                return ['image' => 'def.png', 'thumbnail' => 'def.png'];
            }

            $ext = pathinfo($companyLogo, PATHINFO_EXTENSION) ?: 'png';
            $baseName = 'ssl_auto_logo_' . now()->format('YmdHis') . '_' . Str::lower(Str::random(6)) . '.' . $ext;
            $thumbName = 'ssl_auto_thumb_' . now()->format('YmdHis') . '_' . Str::lower(Str::random(6)) . '.' . $ext;
            $productDir = storage_path('app/public/product');
            $thumbDir = storage_path('app/public/product/thumbnail');
            File::ensureDirectoryExists($productDir);
            File::ensureDirectoryExists($thumbDir);
            File::copy($sourcePath, $productDir . DIRECTORY_SEPARATOR . $baseName);
            File::copy($sourcePath, $thumbDir . DIRECTORY_SEPARATOR . $thumbName);

            return ['image' => $baseName, 'thumbnail' => $thumbName];
        } catch (\Throwable $e) {
            return ['image' => 'def.png', 'thumbnail' => 'def.png'];
        }
    }

    private function randomBangladeshCustomerProfile(): array
    {
        $profiles = [
            ['name' => 'Rahim Ahmed', 'email' => 'rahim.ahmed01@gmail.com', 'phone' => '01700000001', 'address' => 'House 12, Road 5, Mirpur', 'city' => 'Dhaka', 'state' => 'Dhaka', 'postcode' => '1216'],
            ['name' => 'Karim Hossain', 'email' => 'karim.hossain02@gmail.com', 'phone' => '01800000002', 'address' => 'House 8, Road 2, Agrabad', 'city' => 'Chattogram', 'state' => 'Chattogram', 'postcode' => '4100'],
            ['name' => 'Hasan Mahmud', 'email' => 'hasan.mahmud03@gmail.com', 'phone' => '01900000003', 'address' => 'House 21, Uposhohor', 'city' => 'Sylhet', 'state' => 'Sylhet', 'postcode' => '3100'],
            ['name' => 'Imran Khan', 'email' => 'imran.khan04@gmail.com', 'phone' => '01600000004', 'address' => 'House 15, Shaheb Bazar', 'city' => 'Rajshahi', 'state' => 'Rajshahi', 'postcode' => '6100'],
            ['name' => 'Nayeem Islam', 'email' => 'nayeem.islam05@gmail.com', 'phone' => '01500000005', 'address' => 'House 9, Sonadanga', 'city' => 'Khulna', 'state' => 'Khulna', 'postcode' => '9000'],
            ['name' => 'Ayesha Akter', 'email' => 'ayesha.akter06@gmail.com', 'phone' => '01300000006', 'address' => 'House 17, Sadar Road', 'city' => 'Barishal', 'state' => 'Barishal', 'postcode' => '8200'],
            ['name' => 'Nusrat Jahan', 'email' => 'nusrat.jahan07@gmail.com', 'phone' => '01400000007', 'address' => 'House 6, Station Road', 'city' => 'Rangpur', 'state' => 'Rangpur', 'postcode' => '5400'],
            ['name' => 'Jannat Sultana', 'email' => 'jannat.sultana08@gmail.com', 'phone' => '01700000008', 'address' => 'House 24, Town Hall Road', 'city' => 'Mymensingh', 'state' => 'Mymensingh', 'postcode' => '2200'],
            ['name' => 'Sakib Rahman', 'email' => 'sakib.rahman09@gmail.com', 'phone' => '01800000009', 'address' => 'House 11, Kandirpar', 'city' => 'Cumilla', 'state' => 'Cumilla', 'postcode' => '3500'],
            ['name' => 'Sumaiya Chowdhury', 'email' => 'sumaiya.chowdhury10@gmail.com', 'phone' => '01900000010', 'address' => 'House 5, B B Road', 'city' => 'Narayanganj', 'state' => 'Narayanganj', 'postcode' => '1400'],
        ];

        $profile = $profiles[array_rand($profiles)];
        $profile['country'] = 'Bangladesh';
        $profile['country_iso3'] = 'BGD';

        return $profile;
    }
}
