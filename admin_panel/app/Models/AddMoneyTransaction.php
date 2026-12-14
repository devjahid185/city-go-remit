<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

class AddMoneyTransaction extends Model
{
    protected $fillable = [
        'user_id',
        'email',
        'name',
        'phone',
        'amount',
        'currency',
        'transaction_id',
        'external_payment_id',
        'external_transaction_id',
        'gateway',
        'payment_url',
        'status',
        'meta',
        'credited_at',
        'processed_at',
    ];

    protected function casts(): array
    {
        return [
            'amount' => 'decimal:2',
            'meta' => 'array',
            'credited_at' => 'datetime',
            'processed_at' => 'datetime',
        ];
    }

    public function user(): BelongsTo
    {
        return $this->belongsTo(User::class);
    }
}
