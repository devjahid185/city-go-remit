<?php

namespace App\Http\Controllers\Admin;

use App\CPU\Helpers;
use App\Http\Controllers\Controller;
use App\Model\BusinessSetting;
use Brian2694\Toastr\Facades\Toastr;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Mail;
use Illuminate\Support\Facades\Log;

class MailController extends Controller
{
    public function index()
    {
        return view('admin-views.business-settings.mail.index');
    }

    public function update(Request $request)
    {
        $request->validate([
            "name" => 'required',
            "host" => 'required',
            "driver" => 'required',
            "port" => 'required',
            "username" => 'required',
            "email" => 'required',
            "encryption" => 'required',
            "password" => 'required',
        ]);

        if ($request['status'] == 1) {
            $mail_config_sendgrid = BusinessSetting::where(['type' => 'mail_config_sendgrid'])->first();
            $data_mail_sendgrid = json_decode($mail_config_sendgrid['value'], true);


            BusinessSetting::where(['type' => 'mail_config_sendgrid'])->update([
                'value' => json_encode([
                    "status" => 0,
                    "name" => $data_mail_sendgrid['name'],
                    "host" => $data_mail_sendgrid['host'],
                    "driver" => $data_mail_sendgrid['driver'],
                    "port" => $data_mail_sendgrid['port'],
                    "username" => $data_mail_sendgrid['username'],
                    "email_id" => $data_mail_sendgrid['email_id'],
                    "encryption" => $data_mail_sendgrid['encryption'],
                    "password" => $data_mail_sendgrid['password']
                ])
            ]);
        }

        BusinessSetting::where(['type' => 'mail_config'])->update([
            'value' => json_encode([
                "status" => $request['status']??0,
                "name" => $request['name'],
                "host" => $request['host'],
                "driver" => $request['driver'],
                "port" => $request['port'],
                "username" => $request['username'],
                "email_id" => $request['email'],
                "encryption" => $request['encryption'],
                "password" => $request['password']
            ])
        ]);
        Toastr::success(translate('Configuration_updated_successfully'));
        return back();
    }

    public function update_sendgrid(Request $request)
    {
        $request->validate([
            "name" => 'required',
            "host" => 'required',
            "driver" => 'required',
            "port" => 'required',
            "username" => 'required',
            "email" => 'required',
            "encryption" => 'required',
            "password" => 'required',
        ]);

        if ($request['status'] == 1) {
            $mail_config = BusinessSetting::where(['type' => 'mail_config'])->first();
            $data_mail_smtp = json_decode($mail_config['value'], true);

            BusinessSetting::where(['type' => 'mail_config'])->update([
                'value' => json_encode([
                    "status" => 0,
                    "name" => $data_mail_smtp['name'],
                    "host" => $data_mail_smtp['host'],
                    "driver" => $data_mail_smtp['driver'],
                    "port" => $data_mail_smtp['port'],
                    "username" => $data_mail_smtp['username'],
                    "email_id" => $data_mail_smtp['email_id'],
                    "encryption" => $data_mail_smtp['encryption'],
                    "password" => $data_mail_smtp['password']
                ])
            ]);
        }
        BusinessSetting::where(['type' => 'mail_config_sendgrid'])->update([
            'value' => json_encode([
                "status" => $request['status']??0,
                "name" => $request['name'],
                "host" => $request['host'],
                "driver" => $request['driver'],
                "port" => $request['port'],
                "username" => $request['username'],
                "email_id" => $request['email'],
                "encryption" => $request['encryption'],
                "password" => $request['password']
            ])
        ]);
        Toastr::success(translate('SendGrid_Configuration_updated_successfully'));
        return back();
    }

    public function send(Request $request)
    {
        $startedAt = microtime(true);
        $response_flag = 0;
        Log::info('[MAIL_TEST] send_request_received', [
            'email' => $request->email,
            'ip' => $request->ip(),
            'user_agent' => $request->userAgent(),
        ]);
        try {
            $emailServices_smtp = Helpers::get_business_settings('mail_config');
            Log::info('[MAIL_TEST] smtp_config_loaded', [
                'exists' => !empty($emailServices_smtp),
                'status' => (int)($emailServices_smtp['status'] ?? 0),
                'driver' => $emailServices_smtp['driver'] ?? null,
                'host' => $emailServices_smtp['host'] ?? null,
                'port' => $emailServices_smtp['port'] ?? null,
                'from' => $emailServices_smtp['email_id'] ?? null,
            ]);

            if ($emailServices_smtp['status'] == 0) {
                $emailServices_smtp = Helpers::get_business_settings('mail_config_sendgrid');
                Log::info('[MAIL_TEST] fallback_sendgrid_config_loaded', [
                    'exists' => !empty($emailServices_smtp),
                    'status' => (int)($emailServices_smtp['status'] ?? 0),
                    'driver' => $emailServices_smtp['driver'] ?? null,
                    'host' => $emailServices_smtp['host'] ?? null,
                    'port' => $emailServices_smtp['port'] ?? null,
                    'from' => $emailServices_smtp['email_id'] ?? null,
                ]);
            }

            if ($emailServices_smtp['status'] == 1) {
                Log::info('[MAIL_TEST] sending_started', [
                    'to' => $request->email,
                    'driver' => $emailServices_smtp['driver'] ?? null,
                ]);
                Mail::to($request->email)->send(new \App\Mail\TestEmailSender());
                $response_flag = 1;
                Log::info('[MAIL_TEST] sending_success', [
                    'to' => $request->email,
                ]);
            } else {
                Log::warning('[MAIL_TEST] skipped_inactive_config', [
                    'email' => $request->email,
                ]);
            }
        } catch (\Exception $exception) {
            $response_flag = 2;
            Log::error('[MAIL_TEST] sending_failed', [
                'email' => $request->email,
                'error' => $exception->getMessage(),
                'file' => $exception->getFile(),
                'line' => $exception->getLine(),
                'trace' => $exception->getTraceAsString(),
            ]);
        }

        Log::info('[MAIL_TEST] send_request_finished', [
            'email' => $request->email,
            'response_flag' => $response_flag,
            'duration_ms' => (int) round((microtime(true) - $startedAt) * 1000),
        ]);

        return response()->json(['success' => $response_flag]);
    }
}

