<?php

namespace App\Http\Controllers;

use App\Models\BankTransfer;
use App\Models\AddMoneyTransaction;
use App\Models\BillPayment;
use App\Models\DriveOfferOrder;
use App\Models\MobileRecharge;
use App\Models\User;
use App\Models\WalletWithdrawal;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;
use Illuminate\View\View;

class AdminDashboardController extends Controller
{
    public function __invoke(): View
    {
        $modules = [
            'deposit' => ['label' => 'Add Money', 'model' => AddMoneyTransaction::class, 'table' => 'add_money_transactions', 'amount' => 'amount'],
            'recharge' => ['label' => 'Mobile Recharge', 'model' => MobileRecharge::class, 'table' => 'mobile_recharges', 'amount' => Schema::hasTable('mobile_recharges') && Schema::hasColumn('mobile_recharges', 'total_amount') ? 'total_amount' : 'amount'],
            'bill' => ['label' => 'Bill Payment', 'model' => BillPayment::class, 'table' => 'bill_payments', 'amount' => 'total_amount'],
            'bank' => ['label' => 'Bank Transfer', 'model' => BankTransfer::class, 'table' => 'bank_transfers', 'amount' => 'total_amount'],
            'wallet' => ['label' => 'Wallet Withdrawal', 'model' => WalletWithdrawal::class, 'table' => 'wallet_withdrawals', 'amount' => 'total_amount'],
            'drive' => ['label' => 'Drive Offer', 'model' => DriveOfferOrder::class, 'table' => 'drive_offer_orders', 'amount' => 'total_amount'],
        ];

        $summaries = collect($modules)
            ->mapWithKeys(fn (array $module, string $key): array => [
                $key => Schema::hasTable($module['table'])
                    ? $this->summary($module['model']::query(), $module['amount'])
                    : $this->emptySummary(),
            ]);

        $stats = [
            'admins' => User::query()->where('is_admin', true)->count(),
            'users' => User::query()->count(),
            'sessions' => Schema::hasTable('sessions') ? DB::table('sessions')->count() : 0,
            'jobs' => Schema::hasTable('jobs') ? DB::table('jobs')->count() : 0,
            'today_volume' => (float) $summaries->sum('today_volume'),
            'today_transactions' => (int) $summaries->sum('today_total'),
            'pending_transactions' => (int) $summaries->sum('open'),
            'month_volume' => (float) $summaries->sum('month_volume'),
            'wallet_balance' => (float) User::query()->where('is_admin', false)->sum('balance'),
        ];

        $recentAdmins = User::query()
            ->where('is_admin', true)
            ->latest()
            ->limit(5)
            ->get(['name', 'email', 'created_at']);

        return view('admin.dashboard', [
            'stats' => $stats,
            'summaries' => $summaries->map(fn (array $summary, string $key): array => array_merge([
                'label' => $modules[$key]['label'],
            ], $summary)),
            'recentAdmins' => $recentAdmins,
        ]);
    }

    private function summary($query, string $amountColumn): array
    {
        return [
            'total' => (clone $query)->count(),
            'open' => (clone $query)->whereIn('status', ['pending', 'processing'])->count(),
            'successful' => (clone $query)->where('status', 'successful')->count(),
            'failed' => (clone $query)->whereIn('status', ['failed', 'rejected'])->count(),
            'today_total' => (clone $query)->whereDate('created_at', today())->count(),
            'today_volume' => (float) (clone $query)->whereDate('created_at', today())->sum($amountColumn),
            'month_volume' => (float) (clone $query)->whereBetween('created_at', [now()->startOfMonth(), now()->endOfMonth()])->sum($amountColumn),
            'volume' => (float) (clone $query)->sum($amountColumn),
        ];
    }

    private function emptySummary(): array
    {
        return [
            'total' => 0,
            'open' => 0,
            'successful' => 0,
            'failed' => 0,
            'today_total' => 0,
            'today_volume' => 0,
            'month_volume' => 0,
            'volume' => 0,
        ];
    }
}
