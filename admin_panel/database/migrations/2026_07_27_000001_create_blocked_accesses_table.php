<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('blocked_accesses', function (Blueprint $table): void {
            $table->id();
            $table->foreignId('user_id')->nullable()->constrained()->nullOnDelete();
            $table->string('email')->nullable()->index();
            $table->string('device_id')->nullable()->index();
            $table->string('ip_address', 45)->nullable()->index();
            $table->string('reason')->nullable();
            $table->timestamp('blocked_at')->useCurrent();
            $table->timestamps();

            $table->unique(['device_id'], 'blocked_accesses_device_id_unique');
            $table->unique(['ip_address'], 'blocked_accesses_ip_address_unique');
        });

        Schema::table('device_login_logs', function (Blueprint $table): void {
            if (! Schema::hasColumn('device_login_logs', 'device_id')) {
                $table->string('device_id')->nullable()->after('device_name')->index();
            }
        });
    }

    public function down(): void
    {
        Schema::table('device_login_logs', function (Blueprint $table): void {
            if (Schema::hasColumn('device_login_logs', 'device_id')) {
                $table->dropColumn('device_id');
            }
        });

        Schema::dropIfExists('blocked_accesses');
    }
};
