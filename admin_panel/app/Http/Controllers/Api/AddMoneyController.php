<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\AddMoneyTransaction;
use App\Models\AppNotification;
use App\Models\ExchangeRate;
use App\Models\User;
use App\Services\AdminEventNotificationService;
use App\Services\AppServiceSettings;
use App\Services\FirebaseMessagingService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Str;

class AddMoneyController extends Controller
{
    public function complete(Request $request, AppServiceSettings $settings, FirebaseMessagingService $messaging, AdminEventNotificationService $adminNotifier): JsonResponse
    {
        $data = $request->validate([
            'email' => ['required', 'email'],
            'amount' => ['required', 'numeric', 'min:1', 'max:999999999'],
            'payment_id' => ['required', 'string', 'max:120'],
            'payment_url' => ['nullable', 'url', 'max:2000'],
            'external_transaction_id' => ['nullable', 'string', 'max:120'],
            'gateway' => ['nullable', 'string', 'max:40'],
            'name' => ['nullable', 'string', 'max:120'],
            'phone' => ['nullable', 'string', 'max:30'],
            'source_amount' => ['nullable', 'numeric', 'min:0', 'max:999999999'],
            'source_currency' => ['nullable', 'string', 'max:8'],
        ]);

        if (! $settings->serviceEnabled(AppServiceSettings::ADD_MONEY)) {
            return response()->json(['message' => 'Add money service is currently unavailable.'], 403);
        }

        $requestedAmount = round((float) $data['amount'], 2);
        $credit = $this->creditCalculation($data, $requestedAmount);
        $amount = $credit['payment_amount'];
        $creditAmount = $credit['credit_amount'];
        if ($message = $settings->amountLimitMessage(AppServiceSettings::ADD_MONEY, $amount)) {
            return response()->json(['message' => $message], 422);
        }

        $user = User::query()
            ->where('email', $data['email'])
            ->where('is_admin', false)
            ->first();

        if (! $user || $user->isBanned()) {
            return response()->json(['message' => 'Account is not available for add money.'], 403);
        }

        $result = DB::transaction(function () use ($data, $amount, $credit, $creditAmount, $user) {
            $transaction = AddMoneyTransaction::query()
                ->where('external_payment_id', $data['payment_id'])
                ->lockForUpdate()
                ->first();

            if (! $transaction) {
                $transaction = AddMoneyTransaction::query()->create([
                    'user_id' => $user->id,
                    'email' => $user->email,
                    'name' => $data['name'] ?? $user->name,
                    'phone' => $data['phone'] ?? $user->phone,
                    'amount' => $creditAmount,
                    'transaction_id' => 'AM'.now()->format('ymdHis').Str::upper(Str::random(6)),
                    'external_payment_id' => $data['payment_id'],
                    'external_transaction_id' => $data['external_transaction_id'] ?? null,
                    'gateway' => $data['gateway'] ?? 'ssl_commerz',
                    'payment_url' => $data['payment_url'] ?? null,
                    'status' => 'pending',
                    'meta' => array_merge(['source' => 'app_success_link'], $credit),
                ]);
            }

            if ($transaction->status === 'successful') {
                return [
                    'transaction' => $transaction->fresh()->load('user'),
                    'already_successful' => true,
                ];
            }

            $transaction->update([
                'user_id' => $user->id,
                'email' => $user->email,
                'name' => $data['name'] ?? $user->name,
                'phone' => $data['phone'] ?? $user->phone,
                'amount' => $creditAmount,
                'external_transaction_id' => $data['external_transaction_id'] ?? $transaction->external_transaction_id,
                'gateway' => $data['gateway'] ?? $transaction->gateway,
                'payment_url' => $data['payment_url'] ?? $transaction->payment_url,
                'status' => 'successful',
                'credited_at' => now(),
                'processed_at' => now(),
                'meta' => array_merge($transaction->meta ?? [], ['source' => 'app_success_link'], $credit),
            ]);

            $user->increment('balance', $creditAmount);

            return [
                'transaction' => $transaction->fresh()->load('user'),
                'already_successful' => false,
            ];
        });

        $transaction = $result['transaction'];
        if (! $result['already_successful']) {
            $body = 'BDT '.number_format((float) $transaction->amount, 2).' has been added to your TrustRemit balance.';
            AppNotification::query()->create([
                'user_id' => $transaction->user_id,
                'email' => $transaction->email,
                'title' => 'Add Money Successful',
                'body' => $body,
                'type' => 'add_money',
                'data' => ['type' => 'add_money', 'transaction_id' => $transaction->transaction_id],
            ]);
            if ($transaction->user_id) {
                $messaging->sendToUser($transaction->user_id, 'Add Money Successful', $body, [
                    'type' => 'add_money',
                    'action_type' => 'history',
                    'action_value' => $transaction->transaction_id,
                ]);
            }

            $adminNotifier->addMoneyCompleted(
                $transaction,
                (float) ($transaction->meta['payment_amount'] ?? $transaction->amount),
                (float) $transaction->amount,
            );
        }

        return response()->json([
            'message' => $result['already_successful'] ? 'Balance already added successfully.' : 'Balance added successfully.',
            'deposit' => $this->payload($transaction),
            'user' => $this->userPayload($transaction->user),
        ]);
    }

    private function payload(AddMoneyTransaction $transaction): array
    {
        $meta = $transaction->meta ?? [];

        return [
            'id' => $transaction->id,
            'transaction_id' => $transaction->transaction_id,
            'payment_id' => $transaction->external_payment_id,
            'gateway' => $transaction->gateway,
            'amount' => $transaction->amount,
            'currency' => $transaction->currency,
            'payment_amount' => $meta['payment_amount'] ?? $transaction->amount,
            'incentive_amount' => $meta['incentive_bdt'] ?? 0,
            'source_amount' => $meta['source_amount'] ?? null,
            'source_currency' => $meta['source_currency'] ?? null,
            'status' => $transaction->status,
            'pay_url' => $transaction->payment_url,
            'credited_at' => $transaction->credited_at?->toISOString(),
            'created_at' => $transaction->created_at?->toISOString(),
        ];
    }

    private function creditCalculation(array $data, float $requestedPaymentAmount): array
    {
        $sourceAmount = isset($data['source_amount']) ? round((float) $data['source_amount'], 4) : 0;
        $sourceCurrency = strtoupper(trim((string) ($data['source_currency'] ?? '')));

        $rate = $sourceCurrency !== ''
            ? ExchangeRate::query()
                ->where('currency_code', $sourceCurrency)
                ->where('is_active', true)
                ->first()
            : null;

        $incentiveSource = $rate ? (float) $rate->incentive_amount : 0;
        $bdtRate = $rate ? (float) $rate->bdt_rate : 0;
        $paymentAmount = $sourceAmount > 0 && $bdtRate > 0
            ? round($sourceAmount * $bdtRate, 2)
            : $requestedPaymentAmount;
        $incentiveBdt = $sourceAmount > 0 && $incentiveSource > 0
            ? round($sourceAmount * $incentiveSource, 2)
            : 0;

        return [
            'payment_amount' => $paymentAmount,
            'requested_payment_amount' => $requestedPaymentAmount,
            'credit_amount' => round($paymentAmount + $incentiveBdt, 2),
            'incentive_per_unit_bdt' => $incentiveSource,
            'incentive_bdt' => $incentiveBdt,
            'source_amount' => $sourceAmount ?: null,
            'source_currency' => $sourceCurrency ?: null,
            'exchange_rate' => $bdtRate ?: null,
        ];
    }

    private function userPayload(?User $user): ?array
    {
        if (! $user) return null;

        return [
            'id' => $user->id,
            'name' => $user->name,
            'email' => $user->email,
            'phone' => $user->phone,
            'balance' => $user->balance,
        ];
    }
}
