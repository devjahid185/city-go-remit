<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('add_money_transactions', function (Blueprint $table): void {
            $table->id();
            $table->foreignId('user_id')->nullable()->constrained()->nullOnDelete();
            $table->string('email');
            $table->string('name')->nullable();
            $table->string('phone')->nullable();
            $table->decimal('amount', 12, 2);
            $table->string('currency')->default('BDT');
            $table->string('transaction_id')->unique();
            $table->string('external_payment_id')->unique();
            $table->string('external_transaction_id')->nullable();
            $table->string('gateway')->default('ssl_commerz');
            $table->text('payment_url')->nullable();
            $table->string('status')->default('pending');
            $table->json('meta')->nullable();
            $table->timestamp('credited_at')->nullable();
            $table->timestamp('processed_at')->nullable();
            $table->timestamps();

            $table->index(['email', 'created_at']);
            $table->index(['status', 'created_at']);
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('add_money_transactions');
    }
};
