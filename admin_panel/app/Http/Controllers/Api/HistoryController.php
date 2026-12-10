<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\AddMoneyTransaction;
use App\Models\BankTransfer;
use App\Models\BillPayment;
use App\Models\DriveOfferOrder;
use App\Models\MobileRecharge;
use App\Models\User;
use App\Models\WalletWithdrawal;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class HistoryController extends Controller
{
    public function __invoke(Request $request): JsonResponse
    {
        $data = $request->validate([
            'email' => ['required', 'email'],
        ]);

        $email = trim($data['email']);
        $user = User::query()
            ->where('email', $email)
            ->where('is_admin', false)
            ->first();
        $userId = $user?->id;

        $deposits = AddMoneyTransaction::query()
            ->where(function ($query) use ($email, $userId): void {
                $query->where('email', $email);
                if ($userId) {
                    $query->orWhere('user_id', $userId);
                }
            })
            ->latest()
            ->limit(50)
            ->get()
            ->toBase()
            ->map(fn (AddMoneyTransaction $deposit): array => [
                'id' => 'deposit-'.$deposit->id,
                'reference' => $deposit->transaction_id,
                'title' => 'Add Money',
                'subtitle' => $deposit->gateway,
                'category' => 'add_money',
                'direction' => 'in',
                'amount' => (float) $deposit->amount,
                'currency' => $deposit->currency,
                'status' => $deposit->status,
                'created_at' => $deposit->created_at?->toISOString(),
                'processed_at' => $deposit->processed_at?->toISOString(),
                'meta' => [
                    'gateway' => $deposit->gateway,
                    'payment_id' => $deposit->external_payment_id,
                    'external_transaction_id' => $deposit->external_transaction_id,
                ],
            ]);

        $recharges = MobileRecharge::query()
            ->where(function ($query) use ($email, $userId): void {
                $query->where('email', $email);
                if ($userId) {
                    $query->orWhere('user_id', $userId);
                }
            })
            ->latest()
            ->limit(50)
            ->get()
            ->toBase()
            ->map(fn (MobileRecharge $recharge): array => [
                'id' => 'recharge-'.$recharge->id,
                'reference' => $recharge->transaction_id,
                'title' => $recharge->operator.' Recharge',
                'subtitle' => $recharge->mobile_number,
                'category' => 'recharge',
                'direction' => 'out',
                'amount' => (float) $recharge->amount,
                'currency' => 'BDT',
                'status' => $recharge->status,
                'created_at' => $recharge->created_at?->toISOString(),
                'processed_at' => $recharge->processed_at?->toISOString(),
                'meta' => [
                    'operator' => $recharge->operator,
                    'mobile_number' => $recharge->mobile_number,
                    'admin_note' => $recharge->admin_note,
                ],
            ]);

        $billPayments = BillPayment::query()
            ->where(function ($query) use ($email, $userId): void {
                $query->where('email', $email);
                if ($userId) {
                    $query->orWhere('user_id', $userId);
                }
            })
            ->latest()
            ->limit(50)
            ->get()
            ->toBase()
            ->map(fn (BillPayment $bill): array => [
                'id' => 'bill-'.$bill->id,
                'reference' => $bill->transaction_id,
                'title' => $bill->provider.' Bill',
                'subtitle' => $bill->account_number,
                'category' => 'bill',
                'direction' => 'out',
                'amount' => (float) $bill->total_amount,
                'currency' => 'BDT',
                'status' => $bill->status,
                'created_at' => $bill->created_at?->toISOString(),
                'processed_at' => $bill->processed_at?->toISOString(),
                'meta' => [
                    'bill_category' => $bill->category,
                    'provider' => $bill->provider,
                    'account_number' => $bill->account_number,
                    'billing_period' => $bill->billing_period,
                    'admin_note' => $bill->admin_note,
                ],
            ]);

        $bankTransfers = BankTransfer::query()
            ->where(function ($query) use ($email, $userId): void {
                $query->where('email', $email);
                if ($userId) {
                    $query->orWhere('user_id', $userId);
                }
            })
            ->latest()
            ->limit(50)
            ->get()
            ->toBase()
            ->map(fn (BankTransfer $transfer): array => [
                'id' => 'bank-transfer-'.$transfer->id,
                'reference' => $transfer->transaction_id,
                'title' => $transfer->bank_name.' Transfer',
                'subtitle' => $transfer->account_number,
                'category' => 'bank_transfer',
                'direction' => 'out',
                'amount' => (float) $transfer->total_amount,
                'currency' => 'BDT',
                'status' => $transfer->status,
                'created_at' => $transfer->created_at?->toISOString(),
                'processed_at' => $transfer->processed_at?->toISOString(),
                'meta' => [
                    'bank_name' => $transfer->bank_name,
                    'branch_name' => $transfer->branch_name,
                    'account_name' => $transfer->account_name,
                    'account_number' => $transfer->account_number,
                    'admin_note' => $transfer->admin_note,
                ],
            ]);

        $walletWithdrawals = WalletWithdrawal::query()
            ->where(function ($query) use ($email, $userId): void {
                $query->where('email', $email);
                if ($userId) {
                    $query->orWhere('user_id', $userId);
                }
            })
            ->latest()
            ->limit(50)
            ->get()
            ->toBase()
            ->map(fn (WalletWithdrawal $withdrawal): array => [
                'id' => 'wallet-withdrawal-'.$withdrawal->id,
                'reference' => $withdrawal->transaction_id,
                'title' => $withdrawal->wallet_provider.' Wallet Withdraw',
                'subtitle' => $withdrawal->wallet_number,
                'category' => 'wallet_withdrawal',
                'direction' => 'out',
                'amount' => (float) $withdrawal->total_amount,
                'currency' => 'BDT',
                'status' => $withdrawal->status,
                'created_at' => $withdrawal->created_at?->toISOString(),
                'processed_at' => $withdrawal->processed_at?->toISOString(),
                'meta' => [
                    'wallet_provider' => $withdrawal->wallet_provider,
                    'wallet_number' => $withdrawal->wallet_number,
                    'account_name' => $withdrawal->account_name,
                    'admin_note' => $withdrawal->admin_note,
                ],
            ]);

        $driveOfferOrders = DriveOfferOrder::query()
            ->where(function ($query) use ($email, $userId): void {
                $query->where('email', $email);
                if ($userId) {
                    $query->orWhere('user_id', $userId);
                }
            })
            ->latest()
            ->limit(50)
            ->get()
            ->toBase()
            ->map(fn (DriveOfferOrder $order): array => [
                'id' => 'drive-offer-'.$order->id,
                'reference' => $order->transaction_id,
                'title' => $order->operator.' Internet Offer',
                'subtitle' => $order->offer_title,
                'category' => 'drive_offer',
                'direction' => 'out',
                'amount' => (float) $order->total_amount,
                'currency' => 'BDT',
                'status' => $order->status,
                'created_at' => $order->created_at?->toISOString(),
                'processed_at' => $order->processed_at?->toISOString(),
                'meta' => [
                    'operator' => $order->operator,
                    'mobile_number' => $order->mobile_number,
                    'data_amount' => $order->data_amount,
                    'validity' => $order->validity,
                    'admin_note' => $order->admin_note,
                ],
            ]);

        $histories = $recharges
            ->merge($deposits)
            ->merge($billPayments)
            ->merge($bankTransfers)
            ->merge($walletWithdrawals)
            ->merge($driveOfferOrders)
            ->sortByDesc('created_at')
            ->values();

        return response()->json([
            'message' => 'History loaded successfully.',
            'summary' => [
                'total' => $histories->count(),
                'in' => $deposits->count(),
                'out' => $histories->count() - $deposits->count(),
                'add_money' => $deposits->count(),
                'recharge' => $recharges->count(),
                'bank_transfer' => $bankTransfers->count(),
                'wallet_withdrawal' => $walletWithdrawals->count(),
                'drive_offer' => $driveOfferOrders->count(),
                'pending' => $histories->where('status', 'pending')->count(),
            ],
            'histories' => $histories,
        ]);
    }
}
