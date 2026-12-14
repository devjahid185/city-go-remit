<?php

namespace App\Http\Controllers\api\v4;

use Illuminate\Http\Request;
use App\Http\Controllers\Controller;
use Illuminate\Support\Facades\Http;
use Illuminate\Support\Str;

class BkashPaymentControllerr extends Controller
{
    private $base_url;
    private $app_key;
    private $app_secret;
    private $username;
    private $password;

    public function __construct()
    {
        $this->base_url = 'https://tokenized.pay.bka.sh/v1.2.0-beta'; // Change to live if needed
        $this->app_key = env('BKASH_APP_KEY');
        $this->app_secret = env('BKASH_APP_SECRET');
        $this->username = env('BKASH_USERNAME');
        $this->password = env('BKASH_PASSWORD');
    }

    private function getToken()
    {
        $response = Http::withHeaders([
            'Content-Type' => 'application/json',
            'username' => $this->username,
            'password' => $this->password,
        ])->post($this->base_url . '/tokenized/checkout/token/grant', [
            'app_key' => $this->app_key,
            'app_secret' => $this->app_secret,
        ]);

        return $response->json()['id_token'] ?? null;
    }

    public function createPayment(Request $request)
    {
        $request->validate([
            'amount' => 'required',
            'intent' => 'required',
            'reference' => 'required',
            'merchant_invoice_number' => 'required',
        ]);

        // Generate UUID for payment_id
        $payment_id = (string) Str::uuid();

        // You can optionally save it in database for future reference

        return response()->json([
            'payment_id' => $payment_id,
        ]);
    }

    public function makeTokenizePayment(Request $request)
{
    $request->validate([
        'payment_id' => 'required|uuid',
        'amount' => 'required|numeric|min:1',
    ]);

    $token = $this->getToken();
    if (!$token) {
        return response()->json(['message' => 'Unable to get token'], 400);
    }

    $callbackUrl = url("/bkash-callback?payment_id={$request->payment_id}");

    $payload = [
        'mode' => '0011',
        'payerReference' => '017xxxxxxxx', // আপনি চাইলে এটা dynamic করতে পারেন
        'callbackURL' => $callbackUrl,
        'amount' => number_format($request->amount, 2, '.', ''), // Ensure 2 decimal places
        'currency' => 'BDT',
        'intent' => 'sale',
        'merchantInvoiceNumber' => 'INV-' . time(),
    ];

    $response = Http::withHeaders([
        'Content-Type' => 'application/json',
        'authorization' => $token,
        'x-app-key' => $this->app_key,
    ])->post($this->base_url . '/tokenized/checkout/create', $payload);

    $res = $response->json();

    if (isset($res['bkashURL'])) {
        return response()->json([
            'redirect_url' => $res['bkashURL'],
            'paymentID' => $res['paymentID'] ?? null
        ]);
    }

    return response()->json(['message' => 'Create Payment Failed', 'data' => $res], 400);
}


    public function executePayment(Request $request)
    {
        $paymentId = $request->query('payment_id');
        if (!$paymentId) return response()->json(['message' => 'Invalid payment ID'], 400);

        $token = $this->getToken();
        if (!$token) return response()->json(['message' => 'Unable to get token'], 400);

        $response = Http::withHeaders([
            'Content-Type' => 'application/json',
            'authorization' => $token,
            'x-app-key' => $this->app_key,
        ])->post($this->base_url . '/tokenized/checkout/execute', [
            'paymentID' => $paymentId,
        ]);

        $res = $response->json();

        if (isset($res['transactionStatus']) && $res['transactionStatus'] === 'Completed') {
            return response()->json([
                'success' => true,
                'message' => 'Payment successful',
                'data' => $res,
            ]);
        }

        return response()->json(['message' => 'Payment execution failed', 'data' => $res], 400);
    }
}
