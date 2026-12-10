<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::table('exchange_rates', function (Blueprint $table): void {
            $table->decimal('incentive_amount', 12, 4)->default(0)->after('service_fee');
        });
    }

    public function down(): void
    {
        Schema::table('exchange_rates', function (Blueprint $table): void {
            $table->dropColumn('incentive_amount');
        });
    }
};
