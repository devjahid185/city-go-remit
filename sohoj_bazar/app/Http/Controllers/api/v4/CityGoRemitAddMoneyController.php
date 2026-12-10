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
        $payerName = trim((string) $request->input('name', 'City Go Remit User'));
        $payerEmail = trim((string) $request->input('email', 'citygo.user@example.com'));
        $payerPhone = trim((string) $request->input('phone', '01700000000'));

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
            'payment_mode' => 'city_go_remit_add_money',
            'city_go_user_id' => $request->input('city_go_user_id'),
            'product_id' => $product?->id,
            'product_name' => $product?->name,
            'amount' => $amount,
            'address' => $request->input('address', 'N/A'),
            'city' => $request->input('city', 'Dhaka'),
            'zip' => $request->input('zip', '1200'),
            'country' => $request->input('country', 'Bangladesh'),
        ]);
        $payment->payer_information = json_encode([
            'name' => $payerName !== '' ? $payerName : 'City Go Remit User',
            'email' => $payerEmail !== '' ? $payerEmail : 'citygo.user@example.com',
            'phone' => $payerPhone !== '' ? $payerPhone : '01700000000',
            'address' => $request->input('address', 'N/A'),
            'street_address' => $request->input('address', 'N/A'),
            'city' => $request->input('city', 'Dhaka'),
            'zip' => $request->input('zip', '1200'),
            'country' => $request->input('country', 'Bangladesh'),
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
            ->where('status', 1)
            ->where('unit_price', $amount)
            ->where('name', 'like', 'City Go Remit Add Money%')
            ->orderByDesc('id')
            ->first();

        if ($existing) {
            return $existing;
        }

        $logoAssets = $this->logoAssets();
        $product = new Product();
        $product->name = 'City Go Remit Add Money - BDT ' . number_format($amount, 2, '.', '');
        $product->slug = 'city-go-remit-add-money-' . str_replace('.', '-', number_format($amount, 2, '.', '')) . '-' . Str::lower(Str::random(6));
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
        $product->unit_price = $amount;
        $product->purchase_price = $amount;
        $product->details = 'City Go Remit app wallet add money request.';
        $product->images = json_encode([$logoAssets['image']]);
        $product->thumbnail = $logoAssets['thumbnail'];
        $product->colors = json_encode([]);
        $product->attributes = json_encode([]);
        $product->choice_options = json_encode([]);
        $product->variation = json_encode([]);
        $product->digital_file_ready = json_encode([]);
        $product->meta_title = $product->name;
        $product->meta_description = 'City Go Remit app wallet add money request.';
        $product->status = 1;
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
        $fileName = 'city-go-remit-add-money.png';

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
}
