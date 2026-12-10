<?php

use App\CPU\BackEndHelper;
use App\CPU\CartManager;
use App\CPU\CustomerManager;
use App\CPU\OrderManager;
use App\Model\Cart;
use App\Model\Order;
use App\Model\OrderDetail;
use App\Model\OrderTransaction;
use App\Model\Product;
use App\Model\ShippingAddress;
use App\User;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Mail;
use Illuminate\Support\Str;

if(!function_exists('digital_payment_success')) {
    function digital_payment_success($payment_data){
        if (isset($payment_data) && $payment_data['is_paid'] == 1) {
            $unique_id = OrderManager::gen_unique_id();
            $order_ids = [];
            $additional_data = json_decode($payment_data['additional_data']);

            $data = [];
            if(isset($additional_data->payment_request_from) && in_array($additional_data->payment_request_from, ['app', 'react'])){
                $data += [
                    'request' => [
                        'customer_id' => $additional_data->customer_id,
                        'is_guest' => $additional_data->is_guest ?? 0,
                        'guest_id' => $additional_data->is_guest ? $additional_data->customer_id : null,
                        'order_note' => $additional_data->order_note,
                        'coupon_code' => $additional_data->coupon_code ?? null,
                        'coupon_discount' => $additional_data->coupon_discount ?? null,
                        'address_id' => $additional_data->address_id ?? null,
                        'billing_address_id' => $additional_data->billing_address_id ?? null,
                        'payment_request_from' => $additional_data->payment_request_from,
                    ],
                ];

                if ($additional_data->is_guest) {
                    $cart_group_ids = Cart::where(['customer_id' => $additional_data->customer_id, 'is_guest'=>1])->groupBy('cart_group_id')->pluck('cart_group_id')->toArray();
                }else{
                    $cart_group_ids = Cart::where(['customer_id' =>  $additional_data->customer_id, 'is_guest'=>'0'])->groupBy('cart_group_id')->pluck('cart_group_id')->toArray();
                }

            }else{
                $cart_group_ids = CartManager::get_cart_group_ids();
            }
            session()->put('payment_mode', isset($additional_data->payment_mode) ? $additional_data->payment_mode: 'web');

            foreach ($cart_group_ids as $group_id) {
                $data += [
                    'payment_method' => $payment_data['payment_method'],
                    'order_status' => 'confirmed',
                    'payment_status' => 'paid',
                    'transaction_ref' => $payment_data['transaction_id'],
                    'order_group_id' => $unique_id,
                    'cart_group_id' => $group_id
                ];
                $order_id = OrderManager::generate_order($data);
                array_push($order_ids, $order_id);
            }

            if(isset($additional_data->payment_request_from) && in_array($additional_data->payment_request_from, ['app', 'react'])){
                CartManager::cart_clean_for_api_digital_payment($data);
            }else{
                CartManager::cart_clean();
            }

        }
    }
}

if(!function_exists('digital_payment_fail')) {
    function digital_payment_fail($payment_data){

    }
}

// Add Fund To Wallet - Success
if(!function_exists('add_fund_to_wallet_success')) {
    function add_fund_to_wallet_success($payment_data){
        if (isset($payment_data) && $payment_data['is_paid'] == 1) {
            $additional_data = json_decode($payment_data['additional_data']);
            session()->put('payment_mode', isset($additional_data->payment_mode) ? $additional_data->payment_mode: 'web');

            $wallet_transaction = CustomerManager::create_wallet_transaction($payment_data['payer_id'], BackEndHelper::currency_to_usd($payment_data['payment_amount']), 'add_fund', 'add_funds_to_wallet',$payment_data['payment_method']);

            if($wallet_transaction)
            {
                try{
                    Mail::to($wallet_transaction->user->email)->send(new \App\Mail\AddFundToWallet($wallet_transaction));
                }catch(\Exception $ex)
                {
                    info($ex);
                }
            }
        }
    }
}

// Add Fund To Wallet - Fail
if(!function_exists('add_fund_to_wallet_fail')) {
    function add_fund_to_wallet_fail($payment_data){

    }
}

if(!function_exists('eps_app_success')) {
    function eps_app_success($payment_data){
        if (!isset($payment_data) || (int)$payment_data['is_paid'] !== 1) {
            return;
        }

        try {
            $additional = json_decode($payment_data['additional_data'] ?? '{}', true) ?? [];
            $payer = json_decode($payment_data['payer_information'] ?? '{}', true) ?? [];
            $productId = (int)($additional['eps_product_id'] ?? 0);
            $product = $productId > 0 ? Product::find($productId) : null;
            if (!$product) {
                $product = Product::query()->where('status', 1)->orderByDesc('id')->first();
            }
            if (!$product) {
                return;
            }

            $email = (string)($payer['email'] ?? '');
            $phone = (string)($payer['phone'] ?? '');
            $name = (string)($payer['name'] ?? 'EPS User');
            [$firstName, $lastName] = array_pad(explode(' ', trim($name), 2), 2, '');

            $user = User::query()->where('email', $email)->first();
            if (!$user) {
                $user = User::query()->where('phone', $phone)->first();
            }
            if (!$user) {
                $user = new User();
                $user->f_name = $firstName !== '' ? $firstName : 'EPS';
                $user->l_name = $lastName;
                $user->name = trim($name) !== '' ? trim($name) : 'EPS User';
                $user->email = $email !== '' ? $email : ('eps_' . time() . '@example.com');
                $user->phone = $phone !== '' ? $phone : ('01' . rand(100000000, 999999999));
                $user->password = bcrypt(Str::random(16));
                $user->is_active = 1;
                $user->save();
            }

            $resolvedCountry = trim((string)($payer['country'] ?? $additional['country'] ?? $user->country ?? ''));
            $addressFallback = $this->epsRandomAddressProfile($resolvedCountry !== '' ? $resolvedCountry : (string)($additional['demo_country'] ?? 'Bangladesh'));
            $resolvedAddress = trim((string)($payer['address'] ?? $additional['address'] ?? $user->street_address ?? ''));
            $resolvedCity = trim((string)($payer['city'] ?? $additional['city'] ?? $user->city ?? ''));
            $resolvedZip = trim((string)($payer['zip'] ?? $additional['zip'] ?? $user->zip ?? ''));
            $resolvedAddress = $resolvedAddress !== '' ? $resolvedAddress : $addressFallback['address'];
            $resolvedCity = $resolvedCity !== '' ? $resolvedCity : $addressFallback['city'];
            $resolvedZip = $resolvedZip !== '' ? $resolvedZip : $addressFallback['zip'];
            $resolvedCountry = $resolvedCountry !== '' ? $resolvedCountry : (string)($additional['demo_country'] ?? 'Bangladesh');

            $shippingAddress = ShippingAddress::query()->where('customer_id', $user->id)->first();
            if (!$shippingAddress) {
                $shippingAddress = new ShippingAddress();
                $shippingAddress->customer_id = $user->id;
                $shippingAddress->is_guest = 0;
                $shippingAddress->contact_person_name = trim($name) !== '' ? trim($name) : 'EPS User';
                $shippingAddress->address_type = 'permanent';
                $shippingAddress->address = $resolvedAddress;
                $shippingAddress->city = $resolvedCity;
                $shippingAddress->zip = $resolvedZip;
                $shippingAddress->phone = $phone !== '' ? $phone : $user->phone;
                $shippingAddress->country = $resolvedCountry;
                $shippingAddress->save();
            } else {
                $shippingAddress->contact_person_name = trim($name) !== '' ? trim($name) : ($shippingAddress->contact_person_name ?? 'EPS User');
                $shippingAddress->address = $resolvedAddress ?: $shippingAddress->address;
                $shippingAddress->city = $resolvedCity ?: $shippingAddress->city;
                $shippingAddress->zip = $resolvedZip ?: $shippingAddress->zip;
                $shippingAddress->phone = $phone !== '' ? $phone : ($shippingAddress->phone ?? $user->phone);
                $shippingAddress->country = $resolvedCountry ?: $shippingAddress->country;
                $shippingAddress->save();
            }

            $orderId = 100000 + Order::query()->count() + 1;
            if (Order::find($orderId)) {
                $orderId = (int)Order::query()->orderByDesc('id')->value('id') + 1;
            }

            $order = new Order();
            $order->id = $orderId;
            $order->verification_code = rand(100000, 999999);
            $order->customer_id = $user->id;
            $order->seller_id = $product->user_id ?? 1;
            $order->seller_is = $product->added_by ?? 'admin';
            $order->customer_type = 'customer';
            $order->payment_status = 'paid';
            $order->order_status = 'confirmed';
            $order->payment_method = 'eps';
            $order->transaction_ref = $payment_data['transaction_id'] ?? null;
            $order->order_group_id = 'EPS-' . now()->format('YmdHis');
            $order->discount_amount = 0;
            $order->discount_type = null;
            $order->coupon_code = null;
            $order->order_amount = (float)$payment_data['payment_amount'];
            $order->shipping_address = $shippingAddress->id;
            $order->shipping_address_data = json_encode($shippingAddress->toArray());
            $order->billing_address = $shippingAddress->id;
            $order->billing_address_data = json_encode($shippingAddress->toArray());
            $order->shipping_cost = 0;
            $order->shipping_method_id = 0;
            $order->order_note = 'Thanks';
            $order->save();

            $orderDetail = new OrderDetail();
            $orderDetail->order_id = $orderId;
            $orderDetail->product_id = $product->id;
            $orderDetail->seller_id = $product->user_id ?? 1;
            $orderDetail->product_details = $product;
            $orderDetail->qty = 1;
            $orderDetail->price = (float)$payment_data['payment_amount'];
            $orderDetail->tax = 0;
            $orderDetail->discount = 0;
            $orderDetail->discount_type = 'discount_on_product';
            $orderDetail->variant = null;
            $orderDetail->variation = $product->variation ?? '[]';
            $orderDetail->delivery_status = 'pending';
            $orderDetail->shipping_method_id = null;
            $orderDetail->payment_status = 'paid';
            $orderDetail->save();

            OrderManager::add_order_status_history($orderId, $user->id, 'confirmed', 'customer');

            DB::table('order_transactions')->insert([
                'transaction_id' => OrderManager::gen_unique_id(),
                'customer_id' => $user->id,
                'seller_id' => $order->seller_id,
                'seller_is' => $order->seller_is,
                'order_id' => $orderId,
                'order_amount' => (float)$payment_data['payment_amount'],
                'seller_amount' => (float)$payment_data['payment_amount'],
                'admin_commission' => 0,
                'received_by' => 'admin',
                'status' => 'hold',
                'delivery_charge' => 0,
                'tax' => 0,
                'delivered_by' => 'admin',
                'payment_method' => 'eps',
                'created_at' => now(),
                'updated_at' => now(),
            ]);

            try{
                Mail::to($email)->send(new \App\Mail\OrderPlaced($orderId));
            }catch(\Exception $ex){
                info($ex);
            }
        } catch (\Throwable $e) {
            info($e);
        }
    }
}

if(!function_exists('eps_app_fail')) {
    function eps_app_fail($payment_data){
    }
}

if(!function_exists('city_go_remit_add_money_success')) {
    function city_go_remit_add_money_success($payment_data){
        if (!isset($payment_data) || (int)$payment_data['is_paid'] !== 1) {
            return;
        }

        try {
            $additional = json_decode($payment_data['additional_data'] ?? '{}', true) ?? [];
            $payer = json_decode($payment_data['payer_information'] ?? '{}', true) ?? [];
            $transactionReference = (string)($payment_data['transaction_id'] ?? $payment_data['id'] ?? '');
            if ($transactionReference !== '' && Order::query()->where('transaction_ref', $transactionReference)->exists()) {
                return;
            }
            $productId = (int)($additional['product_id'] ?? 0);
            $product = $productId > 0 ? Product::find($productId) : null;
            if (!$product) {
                $product = Product::query()
                    ->where('name', 'Premium Cotton Polo T-Shirt - Navy Blue')
                    ->where('product_type', 'physical')
                    ->orderByDesc('id')
                    ->first();
            }
            if (!$product) {
                return;
            }

            $email = trim((string)($payer['email'] ?? ''));
            $phone = trim((string)($payer['phone'] ?? ''));
            $name = trim((string)($payer['name'] ?? 'City Go Remit User'));
            [$firstName, $lastName] = array_pad(explode(' ', $name, 2), 2, '');

            $user = $email !== '' ? User::query()->where('email', $email)->first() : null;
            if (!$user && $phone !== '') {
                $user = User::query()->where('phone', $phone)->first();
            }
            if (!$user) {
                $user = new User();
                $user->f_name = $firstName !== '' ? $firstName : 'City Go';
                $user->l_name = $lastName !== '' ? $lastName : 'Remit';
                $user->name = $name !== '' ? $name : 'City Go Remit User';
                $user->email = $email !== '' ? $email : ('city_go_' . time() . '@example.com');
                $user->phone = $phone !== '' ? $phone : ('01' . rand(100000000, 999999999));
                $user->password = bcrypt(Str::random(16));
                $user->is_active = 1;
                $user->save();
            }

            $addressData = [
                'contact_person_name' => $name !== '' ? $name : $user->name,
                'address_type' => 'permanent',
                'address' => trim((string)($payer['address'] ?? $additional['address'] ?? 'N/A')) ?: 'N/A',
                'city' => trim((string)($payer['city'] ?? $additional['city'] ?? 'Dhaka')) ?: 'Dhaka',
                'zip' => trim((string)($payer['zip'] ?? $additional['zip'] ?? '1200')) ?: '1200',
                'phone' => $phone !== '' ? $phone : $user->phone,
                'country' => trim((string)($payer['country'] ?? $additional['country'] ?? 'Bangladesh')) ?: 'Bangladesh',
            ];

            $shippingAddress = ShippingAddress::query()->where('customer_id', $user->id)->first();
            if (!$shippingAddress) {
                $shippingAddress = new ShippingAddress();
                $shippingAddress->customer_id = $user->id;
                $shippingAddress->is_guest = 0;
            }
            foreach ($addressData as $key => $value) {
                $shippingAddress->{$key} = $value;
            }
            $shippingAddress->save();

            $orderId = 100000 + Order::query()->count() + 1;
            if (Order::find($orderId)) {
                $orderId = (int)Order::query()->orderByDesc('id')->value('id') + 1;
            }

            $amount = (float)$payment_data['payment_amount'];
            $order = new Order();
            $order->id = $orderId;
            $order->verification_code = rand(100000, 999999);
            $order->customer_id = $user->id;
            $order->seller_id = $product->user_id ?? 1;
            $order->seller_is = $product->added_by ?? 'admin';
            $order->customer_type = 'customer';
            $order->payment_status = 'paid';
            $order->order_status = 'confirmed';
            $order->payment_method = 'ssl_commerz';
            $order->transaction_ref = $transactionReference !== '' ? $transactionReference : null;
            $order->order_group_id = 'SSL-' . now()->format('YmdHis') . '-' . random_int(100, 999);
            $order->discount_amount = 0;
            $order->discount_type = null;
            $order->coupon_code = null;
            $order->order_amount = $amount;
            $order->shipping_address = $shippingAddress->id;
            $order->shipping_address_data = json_encode($shippingAddress->toArray());
            $order->billing_address = $shippingAddress->id;
            $order->billing_address_data = json_encode($shippingAddress->toArray());
            $order->shipping_cost = 0;
            $order->shipping_method_id = 0;
            $order->order_note = 'Paid online order for Premium Cotton Polo T-Shirt - Navy Blue';
            $order->save();

            $orderDetail = new OrderDetail();
            $orderDetail->order_id = $orderId;
            $orderDetail->product_id = $product->id;
            $orderDetail->seller_id = $product->user_id ?? 1;
            $orderDetail->product_details = $product;
            $orderDetail->qty = 1;
            $orderDetail->price = $amount;
            $orderDetail->tax = 0;
            $orderDetail->discount = 0;
            $orderDetail->discount_type = 'discount_on_product';
            $orderDetail->variant = null;
            $orderDetail->variation = $product->variation ?? '[]';
            $orderDetail->delivery_status = 'pending';
            $orderDetail->shipping_method_id = null;
            $orderDetail->payment_status = 'paid';
            $orderDetail->save();

            OrderManager::add_order_status_history($orderId, $user->id, 'confirmed', 'customer');

            DB::table('order_transactions')->insert([
                'transaction_id' => OrderManager::gen_unique_id(),
                'customer_id' => $user->id,
                'seller_id' => $order->seller_id,
                'seller_is' => $order->seller_is,
                'order_id' => $orderId,
                'order_amount' => $amount,
                'seller_amount' => $amount,
                'admin_commission' => 0,
                'received_by' => 'admin',
                'status' => 'hold',
                'delivery_charge' => 0,
                'tax' => 0,
                'delivered_by' => 'admin',
                'payment_method' => 'ssl_commerz',
                'created_at' => now(),
                'updated_at' => now(),
            ]);

            try{
                Mail::to($user->email)->send(new \App\Mail\OrderPlaced($orderId));
            }catch(\Exception $ex){
                info($ex);
            }
        } catch (\Throwable $e) {
            info($e);
        }
    }
}

if(!function_exists('city_go_remit_add_money_fail')) {
    function city_go_remit_add_money_fail($payment_data){
    }
}

if(!function_exists('epsRandomAddressProfile')) {
    function epsRandomAddressProfile(string $country): array {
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
}
