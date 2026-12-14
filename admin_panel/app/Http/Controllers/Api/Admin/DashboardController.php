<?php

namespace App\Http\Controllers\Api\Admin;

use App\Http\Controllers\Controller;
use App\Models\AddMoneyTransaction;
use App\Models\AppBanner;
use App\Models\AppNotification;
use App\Models\BankTransfer;
use App\Models\BillPayment;
use App\Models\ChatConversation;
use App\Models\DriveOfferOrder;
use App\Models\FirebaseDeviceToken;
use App\Models\MobileRecharge;
use App\Models\User;
use App\Models\WalletWithdrawal;
use Illuminate\Http\JsonResponse;
use Illuminate\Support\Collection;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;

class DashboardController extends Controller
{
    public function __invoke(): JsonResponse
    {
        $hasChats = Schema::hasTable('chat_conversations');
        $hasBanners = Schema::hasTable('app_banners');
        $hasNotifications = Schema::hasTable('app_notifications');
        $hasTokens = Schema::hasTable('firebase_device_tokens');
        $modules = $this->transactionModules();

        $transactionSummaries = collect($modules)
            ->mapWithKeys(fn (array $module, string $key): array => [
                $key => $module['enabled']
                    ? $this->transactionSummary($module['model']::query(), $module['amount_column'])
                    : $this->emptySummary(),
            ]);

        $activeSummaries = $transactionSummaries->filter(fn (array $summary): bool => $summary['available']);

        $totalTransactions = (int) $activeSummaries->sum('total');
        $pendingTransactions = (int) $activeSummaries->sum('pending');
        $successfulTransactions = (int) $activeSummaries->sum('successful');
        $failedTransactions = (int) $activeSummaries->sum('failed');
        $totalVolume = (float) $activeSummaries->sum('volume');
        $todayTransactions = (int) $activeSummaries->sum('today_total');
        $todayVolume = (float) $activeSummaries->sum('today_volume');
        $monthTransactions = (int) $activeSummaries->sum('month_total');
        $monthVolume = (float) $activeSummaries->sum('month_volume');
        $withdrawToday = (float) (
            ($transactionSummaries['bank_transfer']['today_volume'] ?? 0)
            + ($transactionSummaries['wallet_withdrawal']['today_volume'] ?? 0)
        );

        return response()->json([
            'stats' => [
                'users' => User::query()->where('is_admin', false)->count(),
                'active_users' => User::query()->where('is_admin', false)->where('status', 'active')->count(),
                'pending_users' => User::query()->where('is_admin', false)->where('status', 'pending')->count(),
                'admins' => User::query()->where('is_admin', true)->count(),
                'sessions' => Schema::hasTable('sessions') ? DB::table('sessions')->count() : 0,
                'transactions' => $totalTransactions,
                'pending_transactions' => $pendingTransactions,
                'successful_transactions' => $successfulTransactions,
                'failed_transactions' => $failedTransactions,
                'transaction_volume' => $totalVolume,
                'today_transactions' => $todayTransactions,
                'today_volume' => $todayVolume,
                'today_deposit' => (float) ($transactionSummaries['deposit']['today_volume'] ?? 0),
                'today_withdraw' => $withdrawToday,
                'today_recharge' => (float) ($transactionSummaries['mobile_recharge']['today_volume'] ?? 0),
                'today_bill_payment' => (float) ($transactionSummaries['bill_payment']['today_volume'] ?? 0),
                'today_bank_transfer' => (float) ($transactionSummaries['bank_transfer']['today_volume'] ?? 0),
                'today_wallet_withdrawal' => (float) ($transactionSummaries['wallet_withdrawal']['today_volume'] ?? 0),
                'today_drive_offer' => (float) ($transactionSummaries['drive_offer']['today_volume'] ?? 0),
                'month_transactions' => $monthTransactions,
                'month_volume' => $monthVolume,
                'wallet_balance' => (float) User::query()->where('is_admin', false)->sum('balance'),
                'open_chats' => $hasChats ? ChatConversation::query()->whereIn('status', ['open', 'pending'])->count() : 0,
                'active_devices' => $hasTokens ? FirebaseDeviceToken::query()->where('is_active', true)->count() : 0,
                'active_banners' => $hasBanners ? AppBanner::query()->where('is_active', true)->count() : 0,
                'unread_notifications' => $hasNotifications ? AppNotification::query()->whereNull('read_at')->count() : 0,
            ],
            'today_summary' => [
                'deposit' => ['label' => 'Add Money', 'count' => (int) ($transactionSummaries['deposit']['today_total'] ?? 0), 'volume' => (float) ($transactionSummaries['deposit']['today_volume'] ?? 0)],
                'withdraw' => ['label' => 'Total Withdraw', 'count' => (int) (($transactionSummaries['bank_transfer']['today_total'] ?? 0) + ($transactionSummaries['wallet_withdrawal']['today_total'] ?? 0)), 'volume' => $withdrawToday],
                'recharge' => ['label' => 'Mobile Recharge', 'count' => (int) ($transactionSummaries['mobile_recharge']['today_total'] ?? 0), 'volume' => (float) ($transactionSummaries['mobile_recharge']['today_volume'] ?? 0)],
                'bill_payment' => ['label' => 'Bill Payment', 'count' => (int) ($transactionSummaries['bill_payment']['today_total'] ?? 0), 'volume' => (float) ($transactionSummaries['bill_payment']['today_volume'] ?? 0)],
                'bank_transfer' => ['label' => 'Bank Transfer', 'count' => (int) ($transactionSummaries['bank_transfer']['today_total'] ?? 0), 'volume' => (float) ($transactionSummaries['bank_transfer']['today_volume'] ?? 0)],
                'wallet_withdrawal' => ['label' => 'Wallet Withdrawal', 'count' => (int) ($transactionSummaries['wallet_withdrawal']['today_total'] ?? 0), 'volume' => (float) ($transactionSummaries['wallet_withdrawal']['today_volume'] ?? 0)],
                'drive_offer' => ['label' => 'Drive Offer', 'count' => (int) ($transactionSummaries['drive_offer']['today_total'] ?? 0), 'volume' => (float) ($transactionSummaries['drive_offer']['today_volume'] ?? 0)],
            ],
            'transaction_modules' => $transactionSummaries->map(fn (array $summary, string $key): array => array_merge([
                'label' => $modules[$key]['label'],
            ], $summary))->all(),
            'status_breakdown' => [
                'pending' => $pendingTransactions,
                'successful' => $successfulTransactions,
                'failed' => $failedTransactions,
                'processing' => (int) $activeSummaries->sum('processing'),
                'refunded' => (int) $activeSummaries->sum('refunded'),
                'cancelled' => (int) $activeSummaries->sum('cancelled'),
            ],
            'daily_trend' => $this->dailyTrend(),
            'pending_queues' => [
                'deposits' => (int) ($transactionSummaries['deposit']['open'] ?? 0),
                'recharges' => (int) ($transactionSummaries['mobile_recharge']['open'] ?? 0),
                'bill_payments' => (int) ($transactionSummaries['bill_payment']['open'] ?? 0),
                'bank_transfers' => (int) ($transactionSummaries['bank_transfer']['open'] ?? 0),
                'wallet_withdrawals' => (int) ($transactionSummaries['wallet_withdrawal']['open'] ?? 0),
                'drive_offers' => (int) ($transactionSummaries['drive_offer']['open'] ?? 0),
                'chats' => $hasChats ? ChatConversation::query()->whereIn('status', ['open', 'pending'])->count() : 0,
            ],
            'recent_activity' => $this->recentActivity(),
            'recent_users' => User::query()
                ->where('is_admin', false)
                ->latest()
                ->limit(6)
                ->get(['id', 'name', 'email', 'phone', 'status', 'is_admin', 'created_at']),
        ]);
    }

    private function transactionSummary($query, string $amountColumn): array
    {
        return [
            'available' => true,
            'total' => (clone $query)->count(),
            'pending' => (clone $query)->where('status', 'pending')->count(),
            'processing' => (clone $query)->where('status', 'processing')->count(),
            'open' => (clone $query)->whereIn('status', ['pending', 'processing'])->count(),
            'successful' => (clone $query)->where('status', 'successful')->count(),
            'failed' => (clone $query)->whereIn('status', ['failed', 'rejected'])->count(),
            'refunded' => (clone $query)->where('status', 'refunded')->count(),
            'cancelled' => (clone $query)->where('status', 'cancelled')->count(),
            'volume' => (float) (clone $query)->sum($amountColumn),
            'today_total' => (clone $query)->whereDate('created_at', today())->count(),
            'today_successful' => (clone $query)->whereDate('created_at', today())->where('status', 'successful')->count(),
            'today_pending' => (clone $query)->whereDate('created_at', today())->whereIn('status', ['pending', 'processing'])->count(),
            'today_volume' => (float) (clone $query)->whereDate('created_at', today())->sum($amountColumn),
            'month_total' => (clone $query)->whereBetween('created_at', [now()->startOfMonth(), now()->endOfMonth()])->count(),
            'month_successful' => (clone $query)->whereBetween('created_at', [now()->startOfMonth(), now()->endOfMonth()])->where('status', 'successful')->count(),
            'month_volume' => (float) (clone $query)->whereBetween('created_at', [now()->startOfMonth(), now()->endOfMonth()])->sum($amountColumn),
        ];
    }

    private function emptySummary(): array
    {
        return [
            'available' => false,
            'total' => 0,
            'pending' => 0,
            'processing' => 0,
            'open' => 0,
            'successful' => 0,
            'failed' => 0,
            'refunded' => 0,
            'cancelled' => 0,
            'volume' => 0,
            'today_total' => 0,
            'today_successful' => 0,
            'today_pending' => 0,
            'today_volume' => 0,
            'month_total' => 0,
            'month_successful' => 0,
            'month_volume' => 0,
        ];
    }

    private function transactionModules(): array
    {
        return [
            'deposit' => [
                'label' => 'Add Money',
                'model' => AddMoneyTransaction::class,
                'amount_column' => 'amount',
                'enabled' => Schema::hasTable('add_money_transactions'),
            ],
            'mobile_recharge' => [
                'label' => 'Mobile Recharge',
                'model' => MobileRecharge::class,
                'amount_column' => Schema::hasTable('mobile_recharges') && Schema::hasColumn('mobile_recharges', 'total_amount') ? 'total_amount' : 'amount',
                'enabled' => Schema::hasTable('mobile_recharges'),
            ],
            'bill_payment' => [
                'label' => 'Bill Payment',
                'model' => BillPayment::class,
                'amount_column' => 'total_amount',
                'enabled' => Schema::hasTable('bill_payments'),
            ],
            'bank_transfer' => [
                'label' => 'Bank Transfer',
                'model' => BankTransfer::class,
                'amount_column' => 'total_amount',
                'enabled' => Schema::hasTable('bank_transfers'),
            ],
            'wallet_withdrawal' => [
                'label' => 'Wallet Withdrawal',
                'model' => WalletWithdrawal::class,
                'amount_column' => 'total_amount',
                'enabled' => Schema::hasTable('wallet_withdrawals'),
            ],
            'drive_offer' => [
                'label' => 'Drive Offer',
                'model' => DriveOfferOrder::class,
                'amount_column' => 'total_amount',
                'enabled' => Schema::hasTable('drive_offer_orders'),
            ],
        ];
    }

    private function dailyTrend(): array
    {
        return collect(range(6, 0))
            ->map(function (int $daysAgo): array {
                $date = today()->subDays($daysAgo);

                return [
                    'date' => $date->format('M d'),
                    'transactions' => $this->countForDate($date),
                    'volume' => $this->volumeForDate($date),
                ];
            })
            ->values()
            ->all();
    }

    private function countForDate($date): int
    {
        return collect([
            Schema::hasTable('add_money_transactions') ? AddMoneyTransaction::query()->whereDate('created_at', $date)->count() : 0,
            Schema::hasTable('mobile_recharges') ? MobileRecharge::query()->whereDate('created_at', $date)->count() : 0,
            Schema::hasTable('bill_payments') ? BillPayment::query()->whereDate('created_at', $date)->count() : 0,
            Schema::hasTable('bank_transfers') ? BankTransfer::query()->whereDate('created_at', $date)->count() : 0,
            Schema::hasTable('wallet_withdrawals') ? WalletWithdrawal::query()->whereDate('created_at', $date)->count() : 0,
            Schema::hasTable('drive_offer_orders') ? DriveOfferOrder::query()->whereDate('created_at', $date)->count() : 0,
        ])->sum();
    }

    private function volumeForDate($date): float
    {
        return (float) collect([
            Schema::hasTable('add_money_transactions') ? AddMoneyTransaction::query()->whereDate('created_at', $date)->sum('amount') : 0,
            Schema::hasTable('mobile_recharges') ? MobileRecharge::query()->whereDate('created_at', $date)->sum('amount') : 0,
            Schema::hasTable('bill_payments') ? BillPayment::query()->whereDate('created_at', $date)->sum('total_amount') : 0,
            Schema::hasTable('bank_transfers') ? BankTransfer::query()->whereDate('created_at', $date)->sum('total_amount') : 0,
            Schema::hasTable('wallet_withdrawals') ? WalletWithdrawal::query()->whereDate('created_at', $date)->sum('total_amount') : 0,
            Schema::hasTable('drive_offer_orders') ? DriveOfferOrder::query()->whereDate('created_at', $date)->sum('total_amount') : 0,
        ])->sum();
    }

    private function recentActivity(): array
    {
        $items = collect()
            ->merge($this->recentTransactions(AddMoneyTransaction::class, 'add_money_transactions', 'Add Money', 'amount'))
            ->merge($this->recentTransactions(MobileRecharge::class, 'mobile_recharges', 'Recharge', 'amount'))
            ->merge($this->recentTransactions(BillPayment::class, 'bill_payments', 'Bill Payment', 'total_amount'))
            ->merge($this->recentTransactions(BankTransfer::class, 'bank_transfers', 'Bank Transfer', 'total_amount'))
            ->merge($this->recentTransactions(WalletWithdrawal::class, 'wallet_withdrawals', 'Wallet Withdrawal', 'total_amount'))
            ->merge($this->recentTransactions(DriveOfferOrder::class, 'drive_offer_orders', 'Drive Offer', 'total_amount'));

        return $items
            ->sortByDesc('created_at')
            ->take(10)
            ->values()
            ->all();
    }

    private function recentTransactions(string $model, string $table, string $type, string $amountColumn): Collection
    {
        if (! Schema::hasTable($table)) {
            return collect();
        }

        return $model::query()
            ->latest()
            ->limit(6)
            ->get()
            ->map(fn ($item): array => [
                'id' => $table.'-'.$item->id,
                'type' => $type,
                'reference' => $item->transaction_id,
                'email' => $item->email,
                'amount' => (float) $item->{$amountColumn},
                'status' => $item->status,
                'created_at' => $item->created_at?->toISOString(),
            ]);
    }
}
