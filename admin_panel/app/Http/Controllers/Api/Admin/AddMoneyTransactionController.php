<?php

namespace App\Http\Controllers\Api\Admin;

use App\Http\Controllers\Controller;
use App\Http\Controllers\Api\Admin\Concerns\BulkDeletesRecords;
use App\Models\AddMoneyTransaction;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Validation\Rule;

class AddMoneyTransactionController extends Controller
{
    use BulkDeletesRecords;

    public function index(Request $request): JsonResponse
    {
        $filters = $request->validate([
            'search' => ['nullable', 'string', 'max:255'],
            'status' => ['nullable', Rule::in($this->statuses())],
        ]);

        $baseQuery = AddMoneyTransaction::query();

        $deposits = AddMoneyTransaction::query()
            ->with('user:id,name,email,phone,balance')
            ->when($filters['search'] ?? null, function ($query, string $search): void {
                $query->where(function ($query) use ($search): void {
                    $query->where('transaction_id', 'like', "%{$search}%")
                        ->orWhere('external_payment_id', 'like', "%{$search}%")
                        ->orWhere('external_transaction_id', 'like', "%{$search}%")
                        ->orWhere('email', 'like', "%{$search}%")
                        ->orWhere('phone', 'like', "%{$search}%")
                        ->orWhere('name', 'like', "%{$search}%");
                });
            })
            ->when($filters['status'] ?? null, fn ($query, string $status) => $query->where('status', $status))
            ->latest()
            ->paginate(12)
            ->through(fn (AddMoneyTransaction $transaction): array => $this->payload($transaction));

        return response()->json([
            'stats' => [
                'total' => (clone $baseQuery)->count(),
                'successful' => (clone $baseQuery)->where('status', 'successful')->count(),
                'pending' => (clone $baseQuery)->where('status', 'pending')->count(),
                'failed' => (clone $baseQuery)->whereIn('status', ['failed', 'cancelled'])->count(),
                'volume' => (float) (clone $baseQuery)->sum('amount'),
                'today_volume' => (float) (clone $baseQuery)->whereDate('created_at', today())->sum('amount'),
            ],
            'statuses' => $this->statuses(),
            'deposits' => $deposits,
        ]);
    }

    public function destroy(AddMoneyTransaction $deposit): JsonResponse
    {
        $deposit->delete();

        return response()->json([
            'message' => 'Deposit transaction deleted successfully.',
        ]);
    }

    public function bulkDestroy(Request $request): JsonResponse
    {
        return $this->bulkDelete($request, AddMoneyTransaction::class, 'deposit transactions');
    }

    private function statuses(): array
    {
        return ['pending', 'successful', 'failed', 'cancelled'];
    }

    private function payload(AddMoneyTransaction $transaction): array
    {
        $meta = $transaction->meta ?? [];

        return [
            'id' => $transaction->id,
            'user_id' => $transaction->user_id,
            'user' => $transaction->user,
            'email' => $transaction->email,
            'name' => $transaction->name,
            'phone' => $transaction->phone,
            'amount' => (float) $transaction->amount,
            'currency' => $transaction->currency,
            'transaction_id' => $transaction->transaction_id,
            'external_payment_id' => $transaction->external_payment_id,
            'external_transaction_id' => $transaction->external_transaction_id,
            'gateway' => $transaction->gateway,
            'payment_url' => $transaction->payment_url,
            'status' => $transaction->status,
            'payment_amount' => (float) ($meta['payment_amount'] ?? $transaction->amount),
            'requested_payment_amount' => (float) ($meta['requested_payment_amount'] ?? $meta['payment_amount'] ?? $transaction->amount),
            'incentive_amount' => (float) ($meta['incentive_bdt'] ?? 0),
            'source_amount' => $meta['source_amount'] ?? null,
            'source_currency' => $meta['source_currency'] ?? null,
            'exchange_rate' => $meta['exchange_rate'] ?? null,
            'credited_at' => $transaction->credited_at?->toISOString(),
            'processed_at' => $transaction->processed_at?->toISOString(),
            'created_at' => $transaction->created_at?->toISOString(),
            'updated_at' => $transaction->updated_at?->toISOString(),
        ];
    }
}
