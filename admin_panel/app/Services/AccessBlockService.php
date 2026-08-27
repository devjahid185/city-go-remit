<?php

namespace App\Services;

use App\Models\BlockedAccess;
use App\Models\DeviceLoginLog;
use App\Models\User;
use Illuminate\Http\Request;

class AccessBlockService
{
    public function isBlocked(Request $request, ?string $email = null): bool
    {
        $deviceId = $this->deviceId($request);
        $ipAddress = $request->ip();

        return BlockedAccess::query()
            ->where(function ($query) use ($deviceId, $ipAddress, $email): void {
                if ($deviceId) {
                    $query->orWhere('device_id', $deviceId);
                }

                if ($ipAddress) {
                    $query->orWhere('ip_address', $ipAddress);
                }

                if ($email) {
                    $query->orWhere('email', strtolower($email));
                }
            })
            ->exists();
    }

    public function blockUserAccess(User $user, Request $request, ?string $reason = null, bool $includeCurrentRequest = true): void
    {
        $reason = $reason ?: $user->ban_reason ?: 'Account banned by admin.';

        if ($includeCurrentRequest) {
            $this->rememberBlock($user, $user->email, $this->deviceId($request), $request->ip(), $reason);
        }

        DeviceLoginLog::query()
            ->where('user_id', $user->id)
            ->orWhere('email', $user->email)
            ->get(['device_id', 'ip_address'])
            ->each(function (DeviceLoginLog $log) use ($user, $reason): void {
                $this->rememberBlock($user, $user->email, $log->device_id, $log->ip_address, $reason);
            });
    }

    public function unblockUserAccess(User $user): void
    {
        BlockedAccess::query()
            ->where('user_id', $user->id)
            ->orWhere('email', $user->email)
            ->delete();
    }

    public function deviceId(Request $request): ?string
    {
        $deviceId = $request->header('X-Device-Id') ?: $request->input('client_device_id');
        $deviceId = trim((string) $deviceId);

        return $deviceId !== '' ? substr($deviceId, 0, 120) : null;
    }

    private function rememberBlock(User $user, ?string $email, ?string $deviceId, ?string $ipAddress, string $reason): void
    {
        foreach ([
            ['device_id' => $deviceId, 'ip_address' => null],
            ['device_id' => null, 'ip_address' => $ipAddress],
        ] as $identity) {
            if (! $identity['device_id'] && ! $identity['ip_address']) {
                continue;
            }

            BlockedAccess::query()->updateOrCreate($identity, [
                'user_id' => $user->id,
                'email' => $email ? strtolower($email) : null,
                'reason' => $reason,
                'blocked_at' => now(),
            ]);
        }
    }
}
