<?php

namespace App\Services;

use Illuminate\Support\Facades\Log;

class AdminEventNotificationService
{
    public function __construct(private readonly FirebaseMessagingService $messaging)
    {
    }

    public function transactionCreated(
        string $module,
        object $transaction,
        float $amount,
        ?string $summary = null
    ): void {
        $title = 'New '.$module.' Request';
        $reference = (string) ($transaction->transaction_id ?? '');
        $email = (string) ($transaction->email ?? '');
        $body = trim($summary ?: $this->defaultTransactionBody($module, $transaction, $amount, $reference));

        $this->send($title, $body, [
            'type' => 'admin_transaction_event',
            'event' => 'created',
            'module' => $this->moduleKey($module),
            'transaction_id' => $reference,
            'email' => $email,
            'amount' => number_format($amount, 2, '.', ''),
            'action_type' => 'admin_transaction',
            'action_value' => $reference,
        ]);
    }

    public function userRegistered(object $user, string $source = 'email'): void
    {
        $this->send(
            'New User Registered',
            trim(($user->name ?? 'A user').' joined TrustRemit via '.$source.'.'),
            [
                'type' => 'admin_user_event',
                'event' => 'registered',
                'user_id' => (string) ($user->id ?? ''),
                'email' => (string) ($user->email ?? ''),
                'source' => $source,
                'action_type' => 'admin_user',
                'action_value' => (string) ($user->id ?? ''),
            ],
        );
    }

    public function addMoneyCompleted(object $transaction, float $paymentAmount, float $creditAmount): void
    {
        $reference = (string) ($transaction->transaction_id ?? '');

        $this->send(
            'Add Money Completed',
            'Payment BDT '.number_format($paymentAmount, 2).' completed. Balance added BDT '.number_format($creditAmount, 2).'.',
            [
                'type' => 'admin_transaction_event',
                'event' => 'completed',
                'module' => 'add_money',
                'transaction_id' => $reference,
                'email' => (string) ($transaction->email ?? ''),
                'payment_amount' => number_format($paymentAmount, 2, '.', ''),
                'credit_amount' => number_format($creditAmount, 2, '.', ''),
                'action_type' => 'admin_transaction',
                'action_value' => $reference,
            ],
        );
    }

    public function statusChanged(
        string $module,
        object $transaction,
        string $previousStatus,
        string $newStatus,
        float $amount
    ): void {
        $reference = (string) ($transaction->transaction_id ?? '');

        $this->send(
            $module.' Status Changed',
            "{$reference} changed from {$previousStatus} to {$newStatus}. Amount BDT ".number_format($amount, 2).'.',
            [
                'type' => 'admin_transaction_event',
                'event' => 'status_changed',
                'module' => $this->moduleKey($module),
                'transaction_id' => $reference,
                'previous_status' => $previousStatus,
                'status' => $newStatus,
                'amount' => number_format($amount, 2, '.', ''),
                'action_type' => 'admin_transaction',
                'action_value' => $reference,
            ],
        );
    }

    private function send(string $title, string $body, array $data): void
    {
        $result = $this->messaging->sendToAdmins($title, $body, $data);

        Log::info('Admin event notification dispatched.', [
            'title' => $title,
            'type' => $data['type'] ?? null,
            'event' => $data['event'] ?? null,
            'module' => $data['module'] ?? null,
            'success' => $result['success'] ?? 0,
            'failed' => $result['failed'] ?? 0,
        ]);
    }

    private function defaultTransactionBody(string $module, object $transaction, float $amount, string $reference): string
    {
        $email = (string) ($transaction->email ?? 'user');
        return "{$email} submitted {$module} {$reference} for BDT ".number_format($amount, 2).'.';
    }

    private function moduleKey(string $module): string
    {
        return str($module)->lower()->replace([' ', '-'], '_')->toString();
    }
}
