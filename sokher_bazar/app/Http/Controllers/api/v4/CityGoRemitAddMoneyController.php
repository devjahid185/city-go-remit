<?php

namespace App\Http\Controllers\api\v4;

use App\Model\PaymentRequest;
use App\Model\Product;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Routing\Controller;
use Illuminate\Support\Facades\File;
use Illuminate\Support\Facades\Log;
use Illuminate\Support\Facades\Validator;
use Illuminate\Support\Str;

class CityGoRemitAddMoneyController extends Controller
{
    public function init(Request $request): JsonResponse
    {
        $validator = Validator::make($request->all(), [
            'amount' => 'required|numeric|min:10|max:500000',
            'name' => 'nullable|string|max:191',
            'email' => 'nullable|email|max:191',
            'phone' => 'nullable|string|max:30',
            'address' => 'nullable|string|max:255',
            'city' => 'nullable|string|max:100',
            'zip' => 'nullable|string|max:20',
            'country' => 'nullable|string|max:100',
            'city_go_user_id' => 'nullable|string|max:100',
        ]);

        if ($validator->fails()) {
            return response()->json([
                'success' => false,
                'message' => 'Validation failed',
                'errors' => $validator->errors(),
            ], 422);
        }

        $amount = round((float) $request->amount, 2);
        $product = $this->productForAmount($amount);
        $customer = $this->randomBangladeshCustomerProfile();

        $payment = new PaymentRequest();
        $payment->payment_amount = $amount;
        $payment->success_hook = 'city_go_remit_add_money_success';
        $payment->failure_hook = 'city_go_remit_add_money_fail';
        $payment->payer_id = 0;
        $payment->receiver_id = 100;
        $payment->currency_code = 'BDT';
        $payment->payment_method = 'ssl_commerz';
        $payment->additional_data = json_encode([
            'business_name' => 'Sokher Bazar',
            'payment_mode' => 'app_physical_order',
            'city_go_user_id' => $request->input('city_go_user_id'),
            'product_id' => $product?->id,
            'product_name' => $product?->name,
            'product_type' => 'physical',
            'amount' => $amount,
            'address' => $customer['address'],
            'city' => $customer['city'],
            'zip' => $customer['postcode'],
            'country' => $customer['country'],
        ]);
        $payment->payer_information = json_encode([
            'name' => $customer['name'],
            'email' => $customer['email'],
            'phone' => $customer['phone'],
            'address' => $customer['address'],
            'street_address' => $customer['address'],
            'city' => $customer['city'],
            'state' => $customer['state'],
            'zip' => $customer['postcode'],
            'postcode' => $customer['postcode'],
            'country' => $customer['country'],
            'country_iso3' => 'BGD',
        ]);
        $payment->receiver_information = json_encode([
            'name' => 'Sokher Bazar',
            'image' => 'example.png',
        ]);
        $payment->external_redirect_link = null;
        $payment->attribute = 'city_go_remit_add_money';
        $payment->attribute_id = 'city_go_remit_app';
        $payment->payment_platform = 'app';
        $payment->is_paid = 0;
        $payment->save();

        return response()->json([
            'success' => true,
            'message' => 'Payment initialized successfully.',
            'payment_id' => $payment->id,
            'pay_url' => url("payment/sslcommerz/pay/?payment_id={$payment->id}"),
            'amount' => $payment->payment_amount,
            'product_id' => $product?->id,
        ]);
    }

    private function productForAmount(float $amount): ?Product
    {
        $existing = Product::query()
            ->where('added_by', 'admin')
            ->where('category_id', 22)
            ->where('product_type', 'physical')
            ->where('unit_price', $amount)
            ->where('name', 'Premium Cotton Polo T-Shirt - Navy Blue')
            ->orderByDesc('id')
            ->first();

        if ($existing) {
            return $existing;
        }

        $logoAssets = $this->logoAssets();
        $product = new Product();
        $product->name = 'Premium Cotton Polo T-Shirt - Navy Blue';
        $product->slug = 'premium-cotton-polo-t-shirt-navy-blue-' . str_replace('.', '-', number_format($amount, 2, '.', '')) . '-' . Str::lower(Str::random(6));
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
        $product->unit_price = $amount;
        $product->purchase_price = $amount;
        $product->details = 'Premium navy blue cotton polo T-shirt for comfortable everyday wear.';
        $product->images = json_encode([$logoAssets['image']]);
        $product->thumbnail = $logoAssets['thumbnail'];
        $product->colors = json_encode([]);
        $product->attributes = json_encode([]);
        $product->choice_options = json_encode([]);
        $product->variation = json_encode([]);
        $product->digital_file_ready = json_encode([]);
        $product->meta_title = $product->name;
        $product->meta_description = 'Premium navy blue cotton polo T-shirt for comfortable everyday wear.';
        $product->status = 0;
        $product->featured_status = 0;
        $product->request_status = 1;
        $product->shipping_cost = 0;
        $product->save();

        Log::info('[CityGoRemit] add_money_product_created', [
            'product_id' => $product->id,
            'amount' => $amount,
        ]);

        return $product;
    }

    private function logoAssets(): array
    {
        $source = public_path('assets/brand/logo.png');
        $targetDir = public_path('storage/app/public/product');
        $fileName = 'premium-cotton-polo-t-shirt.png';

        if (File::exists($source)) {
            File::ensureDirectoryExists($targetDir);
            File::copy($source, $targetDir . DIRECTORY_SEPARATOR . $fileName);

            return [
                'image' => $fileName,
                'thumbnail' => $fileName,
            ];
        }

        return [
            'image' => 'def.png',
            'thumbnail' => 'def.png',
        ];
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

        return $profile;
    }
}
