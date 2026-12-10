<?php

namespace App\Services;

use App\Models\AppNotification;
use Illuminate\Support\Facades\Log;

class TransactionStatusNotificationService
{
    public function __construct(
        private readonly FirebaseMessagingService $messaging,
        private readonly AdminEventNotificationService $adminNotifier,
    )
    {
    }

    public function mobileRecharge(object $recharge, string $previousStatus): void
    {
        $this->send(
            $recharge,
            $previousStatus,
            'Mobile Recharge',
            'Mobile Recharge Update',
            "Your {$recharge->operator} recharge",
            (float) $recharge->amount,
            $recharge->transaction_id,
        );
    }

    public function billPayment(object $billPayment, string $previousStatus): void
    {
        $this->send(
            $billPayment,
            $previousStatus,
            'Bill Payment',
            'Bill Payment Update',
            "Your {$billPayment->provider} bill payment",
            (float) $billPayment->total_amount,
            $billPayment->transaction_id,
        );
    }

    public function bankTransfer(object $bankTransfer, string $previousStatus): void
    {
        $this->send(
            $bankTransfer,
            $previousStatus,
            'Bank Transfer',
            'Bank Transfer Update',
            "Your {$bankTransfer->bank_name} transfer",
            (float) $bankTransfer->total_amount,
            $bankTransfer->transaction_id,
        );
    }

    public function walletWithdrawal(object $withdrawal, string $previousStatus): void
    {
        $this->send(
            $withdrawal,
            $previousStatus,
            'Wallet Withdrawal',
            'Wallet Withdrawal Update',
            "Your {$withdrawal->wallet_provider} wallet withdrawal",
            (float) $withdrawal->total_amount,
            $withdrawal->transaction_id,
        );
    }

    public function driveOffer(object $order, string $previousStatus): void
    {
        $this->send(
            $order,
            $previousStatus,
            'Drive Offer',
            'Internet Offer Update',
            "Your {$order->operator} internet offer",
            (float) $order->total_amount,
            $order->transaction_id,
        );
    }

    private function send(object $transaction, string $previousStatus, string $module, string $title, string $subject, float $amount, string $transactionId): void
    {
        if ($previousStatus === $transaction->status) {
            return;
        }

        $body = $this->body($subject, $transaction->status, $amount, $transactionId, $transaction->admin_note ?? null);
        $data = [
            'type' => 'transaction_status',
            'action_type' => 'history',
            'action_value' => $transactionId,
            'status' => $transaction->status,
        ];

        AppNotification::query()->create([
            'user_id' => $transaction->user_id,
            'email' => $transaction->email,
            'title' => $title,
            'body' => $body,
            'type' => 'transaction_status',
            'data' => $data,
        ]);

        $result = ['success' => 0, 'failed' => 0];

        if ($transaction->user_id) {
            $result = $this->messaging->sendToUser($transaction->user_id, $title, $body, $data);
        }

        if (! empty($transaction->email) && ($result['success'] ?? 0) < 1) {
            $emailResult = $this->messaging->sendToEmail($transaction->email, $title, $body, $data);
            $result['success'] = (int) ($result['success'] ?? 0) + (int) ($emailResult['success'] ?? 0);
            $result['failed'] = (int) ($result['failed'] ?? 0) + (int) ($emailResult['failed'] ?? 0);
        }

        $this->adminNotifier->statusChanged(
            $module,
            $transaction,
            $previousStatus,
            $transaction->status,
            $amount,
        );

        Log::info('Transaction status notification dispatched.', [
            'transaction_id' => $transactionId,
            'email' => $transaction->email,
            'user_id' => $transaction->user_id,
            'status' => $transaction->status,
            'title' => $title,
            'push_success' => $result['success'] ?? 0,
            'push_failed' => $result['failed'] ?? 0,
        ]);
    }

    private function body(string $subject, string $status, float $amount, string $transactionId, ?string $adminNote): string
    {
        $amountText = 'BDT '.number_format($amount, 2);
        $statusText = match ($status) {
            'successful' => 'has been completed successfully',
            'failed' => 'could not be completed',
            'rejected' => 'has been rejected',
            'refunded' => 'has been refunded',
            'cancelled' => 'has been cancelled',
            'processing' => 'is now processing',
            default => "is now {$status}",
        };

        $message = "{$subject} ({$transactionId}) for {$amountText} {$statusText}.";

        if (in_array($status, ['failed', 'rejected', 'cancelled'], true) && trim((string) $adminNote) !== '') {
            $message .= ' Reason: '.str($adminNote)->limit(90);
        }

        return $message;
    }
}
