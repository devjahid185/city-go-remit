<?php

namespace App\Http\Controllers\Admin;

use App\CPU\BackEndHelper;
use App\CPU\Helpers;
use App\CPU\ImageManager;
use App\CPU\OrderManager;
use App\Http\Controllers\Controller;
use App\Model\BusinessSetting;
use App\Model\DeliveryMan;
use App\Model\DeliveryManTransaction;
use App\Model\DeliverymanWallet;
use App\Model\DeliveryZipCode;
use App\Model\Order;
use App\Model\OrderDetail;
use App\Model\OrderTransaction;
use App\Model\Seller;
use App\Traits\CommonTrait;
use App\Model\ShippingAddress;
use App\User;
use Brian2694\Toastr\Facades\Toastr;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\View;
use Ramsey\Uuid\Uuid;
use function App\CPU\translate;
use App\CPU\CustomerManager;
use App\CPU\Convert;
use App\Model\Customer;
use App\Models\User as ModelsUser;
use Carbon\Carbon;
use Carbon\CarbonPeriod;
use Rap2hpoutre\FastExcel\FastExcel;
use Illuminate\Support\Facades\Log;
use Illuminate\Support\Facades\Http;

class OrderController extends Controller
{
    use CommonTrait;
    public function __construct(
        private DeliveryZipCode $delivery_zip_code,
        private Order $order,
        private Seller $seller,
        private User $user,
    ){

    }

    public function list(Request $request, $status)
    {

        $search = $request['search'];
        $filter = $request['filter'];
        $date_type  = $request['date_type'] ?? 'this_year';
        $from = $request['from'];
        $to = $request['to'];
        $key = $request['search'] ? explode(' ', $request['search']) : '';
        $delivery_man_id = $request['delivery_man_id'];

        Order::where(['checked' => 0])->update(['checked' => 1]);

        $orders = Order::with(['customer', 'seller.shop'])
            ->when($status != 'all', function ($q) use($status){
                $q->where(function ($query) use ($status) {
                    $query->orWhere('order_status', $status);
                });
            })
            ->when($filter,function($q) use($filter){
                $q->when($filter == 'all', function($q){
                    return $q;
                })
                    ->when($filter == 'POS', function ($q){
                        $q->whereHas('details', function ($q){
                            $q->where('order_type', 'POS');
                        });
                    })
                    ->when($filter == 'admin' || $filter == 'seller', function($q) use($filter){
                        $q->whereHas('details', function ($query) use ($filter){
                            $query->whereHas('product', function ($query) use ($filter){
                                $query->where('added_by', $filter);
                            });
                        });
                    });
            })
            ->when($request->has('search') && $search!=null,function ($q) use ($key) {
                $q->where(function($qq) use ($key){
                    foreach ($key as $value) {
                        $qq->where('id', 'like', "%{$value}%")
                            ->orWhere('order_status', 'like', "%{$value}%")
                            ->orWhere('transaction_ref', 'like', "%{$value}%");
                    }});
            })
            ->when($request->has('date_type')&& $request->date_type == "this_year", function($dateQuery) {
                $current_start_year = date('Y-01-01');
                $current_end_year = date('Y-12-31');
                $dateQuery->whereDate('created_at', '>=',$current_start_year)
                    ->whereDate('created_at', '<=',$current_end_year);
            })
            ->when($request->has('date_type')&& $request->date_type == "this_month", function($dateQuery) {
                $current_month_start = date('Y-m-01');
                $current_month_end = date('Y-m-t');
                $dateQuery->whereDate('created_at', '>=',$current_month_start)
                    ->whereDate('created_at', '<=',$current_month_end);
            })
            ->when($request->has('date_type')&& $request->date_type == "this_week", function($dateQuery) {
                $start_week = Carbon::now()->subDays(7)->startOfWeek()->format('Y-m-d');
                $end_week =Carbon::now()->startOfWeek()->format('Y-m-d');
                $dateQuery->whereDate('created_at', '>=',$start_week)
                ->whereDate('created_at', '<=',$end_week );
            })
            ->when($request->has('date_type')&& $request->date_type == "custom_date" && !empty($from) && !empty($to), function($dateQuery) use($from, $to) {
                $dateQuery->whereDate('created_at', '>=',$from)
                    ->whereDate('created_at', '<=',$to);
            })
            ->when($delivery_man_id, function ($q) use($delivery_man_id){
                $q->where(['delivery_man_id'=> $delivery_man_id]);
            })
            ->when($request->customer_id != 'all' && $request->has('customer_id') ,function($query)use($request){
                return $query->where('customer_id',$request->customer_id);
            })
            ->when($request->seller_id != 'all' && $request->has('seller_id') && $request->seller_id != 0 ,function($query)use($request){
                return $query->where(['seller_is'=>'seller','seller_id'=>$request->seller_id]);
            })
            ->when($request->seller_id != 'all' && $request->has('seller_id') && $request->seller_id == 0 ,function($query)use($request){
                return $query->where(['seller_is'=>'admin']);
            })
            ->latest('id')
            ->paginate(Helpers::pagination_limit())
            ->appends([
                'search'=>$request['search'],
                'filter'=>$request['filter'],'from'=>$request['from'],
                'to'=>$request['to'],
                'date_type' =>$request['date_type'],
                'customer_id'=> $request->customer_id,
                'seller_id' => $request->seller_id,
                'delivery_man_id'=>$request['delivery_man_id'],
                ]);

            $pending_query = Order::where(['order_status' => 'pending']);
            $pending_count = $this->common_query_status_count($pending_query, $status, $request);

            $confirmed_query = Order::where(['order_status' => 'confirmed']);
            $confirmed_count = $this->common_query_status_count($confirmed_query, $status, $request);

            $processing_query = Order::where(['order_status' => 'processing']);
            $processing_count = $this->common_query_status_count($processing_query, $status, $request);

            $out_for_delivery_query = Order::where(['order_status' => 'out_for_delivery']);
            $out_for_delivery_count = $this->common_query_status_count($out_for_delivery_query, $status, $request);

            $delivered_query = Order::where(['order_status' => 'delivered']);
            $delivered_count = $this->common_query_status_count($delivered_query, $status, $request);

            $canceled_query = Order::where(['order_status' => 'canceled']);
            $canceled_count = $this->common_query_status_count($canceled_query, $status, $request);

            $returned_query = Order::where(['order_status' => 'returned']);
            $returned_count = $this->common_query_status_count($returned_query, $status, $request);

            $failed_query = Order::where(['order_status' => 'failed']);
            $failed_count = $this->common_query_status_count($failed_query, $status, $request);

            $sellers = $this->seller->with('shop')->where('status','!=','pending')->get();

            $customer = "all";
            if($request->customer_id != 'all' && !is_null($request->customer_id) && $request->has('customer_id')){
                $customer = $this->user->find($request->customer_id);
            }

            $seller_id = $request->seller_id;
            $customer_id = $request->customer_id;

        return view(
                'admin-views.order.list',
                compact(
                    'date_type',
                    'orders',
                    'search',
                    'from', 'to', 'status',
                    'filter',
                    'pending_count',
                    'confirmed_count',
                    'processing_count',
                    'out_for_delivery_count',
                    'delivered_count',
                    'returned_count',
                    'failed_count',
                    'canceled_count',
                    'sellers',
                    'customer',
                    'seller_id',
                    'customer_id',
                )
            );
    }

    public function common_query_status_count($query, $status, $request){
        $search = $request['search'];
        $filter = $request['filter'];
        $from = $request['from'];
        $to = $request['to'];
        $key = $request['search'] ? explode(' ', $request['search']) : '';

            return $query->when($status != 'all', function ($q) use($status){
                $q->where(function ($query) use ($status) {
                    $query->orWhere('order_status', $status);
                });
            })
            ->when($filter,function($q) use($filter) {
                $q->when($filter == 'all', function ($q) {
                    return $q;
                })
                ->when($filter == 'POS', function ($q){
                    $q->whereHas('details', function ($q){
                        $q->where('order_type', 'POS');
                    });
                })
                ->when($filter == 'admin' || $filter == 'seller', function($q) use($filter){
                    $q->whereHas('details', function ($query) use ($filter){
                        $query->whereHas('product', function ($query) use ($filter){
                            $query->where('added_by', $filter);
                        });
                    });
                });
            })
            ->when($request->has('search') && $search!=null,function ($q) use ($key) {
                $q->where(function($qq) use ($key){
                    foreach ($key as $value) {
                        $qq->where('id', 'like', "%{$value}%")
                            ->orWhere('order_status', 'like', "%{$value}%")
                            ->orWhere('transaction_ref', 'like', "%{$value}%");
                    }});
            })->when(!empty($from) && !empty($to), function($dateQuery) use($from, $to) {
                $dateQuery->whereDate('created_at', '>=',$from)
                    ->whereDate('created_at', '<=',$to);
            })->count();
    }

    public function details($id)
    {
        //for edit  address
        $country_restrict_status = Helpers::get_business_settings('delivery_country_restriction');
        $zip_restrict_status = Helpers::get_business_settings('delivery_zip_code_area_restriction');
        $countries = $country_restrict_status ? $this->get_delivery_country_array() : COUNTRIES;
        $zip_codes = $zip_restrict_status ? $this->delivery_zip_code->all() : 0;

        $company_name =BusinessSetting::where('type', 'company_name')->first()->value;
        $company_web_logo =BusinessSetting::where('type', 'company_web_logo')->first()->value;

        $order = $this->order->with('details.product_all_status', 'verification_images' ,'shipping', 'seller.shop', 'offline_payments','delivery_man')->where(['id' => $id])->first();
        
        // 🟡 If tracking ID and service is Steadfast, fetch tracking status
    if ($order->third_party_delivery_tracking_id) {
    try {
        $response = Http::withHeaders([
            'Api-Key' => env('STEADFAST_API_KEY'),
            'Secret-Key' => env('STEADFAST_SECRET_KEY'),
            'Content-Type' => 'application/json',
        ])->get(env('STEADFAST_API_URL') . '/status_by_trackingcode/' . $order->third_party_delivery_tracking_id);

        $res = $response->json();

        if ($response->successful() && isset($res['status']) && $res['status'] === 200) {
            $status = $res['delivery_status'] ?? 'Not Found';
        } else {
            $status = 'Status fetch failed';
        }
    } catch (\Exception $e) {
        \Log::error('STEADFAST TRACKING API ERROR: ' . $e->getMessage());
        $status = 'API error';
    }

    // Set status
    $order->third_party_delivery_tracking_status = $status;

    // Optional: Add status description
    $statusDescriptions = [
        'pending' => 'Consignment is not delivered or cancelled yet.',
        'delivered_approval_pending' => 'Consignment is delivered but waiting for admin approval.',
        'partial_delivered_approval_pending' => 'Consignment is delivered partially and waiting for admin approval.',
        'cancelled_approval_pending' => 'Consignment is cancelled and waiting for admin approval.',
        'unknown_approval_pending' => 'Unknown Pending status. Need contact with the support team.',
        'delivered' => 'Consignment is delivered and balance added.',
        'partial_delivered' => 'Consignment is partially delivered and balance added.',
        'cancelled' => 'Consignment is cancelled and balance updated.',
        'hold' => 'Consignment is held.',
        'in_review' => 'Order is placed and waiting to be reviewed.',
        'unknown' => 'Unknown status. Need contact with the support team.',
        'Not Found' => 'Tracking ID not found or not updated yet.',
        'Status fetch failed' => 'Failed to fetch tracking status.',
        'API error' => 'Could not connect to the tracking API.',
    ];

    $order->third_party_delivery_tracking_status_description = $statusDescriptions[$status] ?? 'Status description not available.';
}


        $physical_product = false;
        foreach($order->details as $product){
            if(isset($product->product) && $product->product->product_type == 'physical'){
                $physical_product = true;
            }
        }

        $linked_orders = Order::where(['order_group_id' => $order['order_group_id']])
            ->whereNotIn('order_group_id', ['def-order-group'])
            ->whereNotIn('id', [$order['id']])
            ->get();

        $total_delivered = Order::where(['seller_id' => $order->seller_id, 'order_status' => 'delivered', 'order_type' => 'default_type'])->count();

        $shipping_method = Helpers::get_business_settings('shipping_method');
        $delivery_men = DeliveryMan::where('is_active', 1)->when($order->seller_is == 'admin', function ($query) {
            $query->where(['seller_id' => 0]);
        })->when($order->seller_is == 'seller' && $shipping_method == 'sellerwise_shipping', function ($query) use ($order) {
            $query->where(['seller_id' => $order['seller_id']]);
        })->when($order->seller_is == 'seller' && $shipping_method == 'inhouse_shipping', function ($query) use ($order) {
            $query->where(['seller_id' => 0]);
        })->get();

        $shipping_address = ShippingAddress::find($order->shipping_address);
        if($order->order_type == 'default_type')
        {
            return view('admin-views.order.order-details', compact('shipping_address','order', 'linked_orders',
                'delivery_men', 'total_delivered', 'company_name', 'company_web_logo', 'physical_product',
                'country_restrict_status','zip_restrict_status','countries','zip_codes'));
        }else{
            return view('admin-views.pos.order.order-details', compact('order', 'company_name', 'company_web_logo'));
        }

    }
    
private function checkFraud($phone)
{
    try {
        $cleanPhone = preg_replace('/\D+/', '', $phone);
        $url = "https://sohojbazar.com/fraud_checker.php?phone=" . urlencode($cleanPhone);

        Log::info("🌐 Initiating cURL fraud check for: {$cleanPhone}");

        $ch = curl_init();
        curl_setopt_array($ch, [
            CURLOPT_URL => $url,
            CURLOPT_RETURNTRANSFER => true,
            CURLOPT_TIMEOUT => 10,
            CURLOPT_SSL_VERIFYPEER => true, // If needed, set false for test
            CURLOPT_SSL_VERIFYHOST => 2,
        ]);

        $response = curl_exec($ch);
        $httpCode = curl_getinfo($ch, CURLINFO_HTTP_CODE);
        $error = curl_error($ch);

        curl_close($ch);

        if ($response === false || $httpCode !== 200) {
            Log::error("❌ Fraud check failed. HTTP Code: {$httpCode}, Error: {$error}");
            throw new \Exception("Fraud check request failed. HTTP {$httpCode}");
        }

        $data = json_decode($response, true);
        Log::info("✅ Fraud check successful", ['response' => $data]);

        return $data;

    } catch (\Exception $e) {
        Log::error("📛 Fraud check failed: " . $e->getMessage());
        return [
            'total_orders' => 0,
            'total_deliveries' => 0,
            'total_returns' => 0,
            'success_percentage' => '0%',
            'fraud_reports' => 0,
            'couriers' => [],
        ];
    }
}



public function ajaxFraudCheck($order_id)
{
    try {
        Log::info("🚚 Fraud AJAX check requested for order_id: {$order_id}");

        $order = Order::findOrFail($order_id);
        $shipping_address = ShippingAddress::find($order->shipping_address);
        $fraud_data = [];

        if ($shipping_address && $shipping_address->phone) {
            Log::info("📦 Found shipping phone: " . $shipping_address->phone);
            $fraud_data = $this->checkFraud($shipping_address->phone);
        } else {
            Log::warning("⚠️ No shipping phone found for order ID: {$order_id}");
        }

        return view('admin-views.order.partials.fraud-check-box', compact('fraud_data'));

    } catch (\Exception $e) {
        Log::error("❌ ajaxFraudCheck failed for order ID {$order_id}: " . $e->getMessage());
        return response()->json(['error' => 'Fraud check failed'], 500);
    }
}




    public function add_delivery_man($order_id, $delivery_man_id)
    {
        if ($delivery_man_id == 0) {
            return response()->json([], 401);
        }
        $order = Order::find($order_id);
        $order->delivery_man_id = $delivery_man_id;
        $order->delivery_type = 'self_delivery';
        $order->delivery_service_name = null;
        $order->third_party_delivery_tracking_id = null;
        $order->save();

        $fcm_token = isset($order->delivery_man) ? $order->delivery_man->fcm_token : null;
        $value = Helpers::order_status_update_message('del_assign') . " ID: " . $order['id'];
        if(!empty($fcm_token)) {
            try {
                if ($value != null) {
                    $data = [
                        'title' => translate('order'),
                        'description' => $value,
                        'order_id' => $order['id'],
                        'image' => '',
                        'type'=>'order'
                    ];

                    if ($order->delivery_man_id) {
                        self::add_deliveryman_push_notification($data, $order->delivery_man_id);
                    }
                    Helpers::send_push_notif_to_device($fcm_token, $data);
                }
            } catch (\Exception $e) {
                Toastr::warning(translate('push_notification_failed_for_DeliveryMan'));
            }
        }

        return response()->json(['status' => true], 200);
    }

    public function status(Request $request)
    {
        $user_id = auth('admin')->id();

        $order = Order::find($request->id);

        if(!$order->is_guest && !isset($order->customer))
        {
            return response()->json(['customer_status'=>0],200);
        }

        $wallet_status = Helpers::get_business_settings('wallet_status');
        $loyalty_point_status = Helpers::get_business_settings('loyalty_point_status');

        if($request->order_status=='delivered' && $order->payment_status !='paid'){

            return response()->json(['payment_status'=>0],200);
        }

        $fcm_token = isset($order->customer) ? $order->customer->cm_firebase_token : null;
        $value = Helpers::order_status_update_message($request->order_status);
$shipping_address = ShippingAddress::find($order->shipping_address);
$phone = $shipping_address?->phone;

if (!empty($phone) && !empty($value)) {
    try {
        $url = "https://sms.mram.com.bd/smsapi";
        $api_key = "C300159466dd41f431a816.27230123"; // Static API Key
        $type = "text"; // or "unicode" for Bangla
        $senderid = "SHOHOJ IT";
        $message = $value;

        // 👉 Logging initial info
        Log::info("📤 Preparing to send SMS", [
            'phone' => $phone,
            'message' => $message,
            'order_id' => $order->id ?? null,
            'customer_id' => $order->customer->id ?? null
        ]);

        $data = [
            'api_key'   => $api_key,
            'type'      => $type,
            'contacts'  => $phone,
            'senderid'  => $senderid,
            'msg'       => $message,
        ];

        // 👉 Logging request body
        Log::debug("📨 SMS POST Data: ", $data);

        $ch = curl_init();
        curl_setopt($ch, CURLOPT_URL, $url);
        curl_setopt($ch, CURLOPT_POST, true);
        curl_setopt($ch, CURLOPT_POSTFIELDS, http_build_query($data));
        curl_setopt($ch, CURLOPT_RETURNTRANSFER, true);
        curl_setopt($ch, CURLOPT_SSL_VERIFYPEER, false);
        $response = curl_exec($ch);
        $httpCode = curl_getinfo($ch, CURLINFO_HTTP_CODE);
        $curlError = curl_error($ch);
        curl_close($ch);

        Log::info("✅ SMS Sent | HTTP Code: {$httpCode} | Response: {$response}");

        if ($curlError) {
            Log::warning("⚠️ cURL Error while sending SMS: " . $curlError);
        }

    } catch (\Exception $e) {
        Log::error("❌ SMS Exception: " . $e->getMessage());
    }
} else {
    Log::warning("⚠️ SMS not sent due to missing phone or message.", [
        'phone' => $phone,
        'message' => $value
    ]);
}

        if(!empty($fcm_token)) {
            try {
                if ($value) {
                    $data = [
                        'title' => translate('Order'),
                        'description' => $value,
                        'order_id' => $order['id'],
                        'image' => '',
                        'type'=>'order'
                    ];
                    Helpers::send_push_notif_to_device($fcm_token, $data);
                }
            } catch (\Exception $e) {
            }
        }

        try {
            $fcm_token_delivery_man = $order->delivery_man->fcm_token;
            if ($request->order_status == 'canceled' && $value != null) {
                $data = [
                    'title' => translate('order'),
                    'description' => $value,
                    'order_id' => $order['id'],
                    'image' => '',
                    'type'=>'order'
                ];
                if($order->delivery_man_id) {
                    self::add_deliveryman_push_notification($data, $order->delivery_man_id);
                }
                Helpers::send_push_notif_to_device($fcm_token_delivery_man, $data);
            }
        } catch (\Exception $e) {
        }

        $order->order_status = $request->order_status;
        OrderManager::stock_update_on_order_status_change($order, $request->order_status);
        $order->save();

        if($loyalty_point_status == 1 && !$order->is_guest)
        {
            if($request->order_status == 'delivered' && $order->payment_status =='paid'){
                CustomerManager::create_loyalty_point_transaction($order->customer_id, $order->id, Convert::default($order->order_amount-$order->shipping_cost), 'order_place');
            }
        }

        $ref_earning_status = BusinessSetting::where('type', 'ref_earning_status')->first()->value ?? 0;
        $ref_earning_exchange_rate = BusinessSetting::where('type', 'ref_earning_exchange_rate')->first()->value ?? 0;

        if(!$order->is_guest && $request->order_status == 'delivered' && $order->payment_status =='paid'){

            $customer = User::find($order->customer_id);
            
            if($customer->is_reseller){
                
                $commision = 0;
                foreach($order->details as $product){
                    if(isset($product->product) && $product->product->reseller_commision){
                        $commision = $commision + ($product->reseller_profit*$product->qty);
                    }
                }
                CustomerManager::create_wallet_transaction($order->customer_id, floatval($commision), 'earned_by_reseller_commision', 'earned_by_commision');
            }
        }
        if(!$order->is_guest && $ref_earning_status == 1 && $request->order_status == 'delivered' && $order->payment_status =='paid'){

            $customer = User::find($order->customer_id);
            $is_first_order = Order::where(['customer_id'=>$order->customer_id,'order_status'=>'delivered','payment_status'=>'paid'])->count();
            $referred_by_user = User::find($customer->referred_by);

            if ($is_first_order == 1 && isset($customer->referred_by) && isset($referred_by_user)){
                CustomerManager::create_wallet_transaction($referred_by_user->id, floatval($ref_earning_exchange_rate), 'add_fund_by_admin', 'earned_by_referral');
            }
        }

        if ($order->delivery_man_id && $request->order_status == 'delivered') {
            $dm_wallet = DeliverymanWallet::where('delivery_man_id', $order->delivery_man_id)->first();
            $cash_in_hand = $order->payment_method == 'cash_on_delivery' ? $order->order_amount : 0;

            if (empty($dm_wallet)) {
                DeliverymanWallet::create([
                    'delivery_man_id' => $order->delivery_man_id,
                    'current_balance' => BackEndHelper::currency_to_usd($order->deliveryman_charge) ?? 0,
                    'cash_in_hand' => BackEndHelper::currency_to_usd($cash_in_hand),
                    'pending_withdraw' => 0,
                    'total_withdraw' => 0,
                ]);
            } else {
                $dm_wallet->current_balance += BackEndHelper::currency_to_usd($order->deliveryman_charge) ?? 0;
                $dm_wallet->cash_in_hand += BackEndHelper::currency_to_usd($cash_in_hand);
                $dm_wallet->save();
            }

            if($order->deliveryman_charge && $request->order_status == 'delivered'){
                DeliveryManTransaction::create([
                    'delivery_man_id' => $order->delivery_man_id,
                    'user_id' => 0,
                    'user_type' => 'admin',
                    'credit' => BackEndHelper::currency_to_usd($order->deliveryman_charge) ?? 0,
                    'transaction_id' => Uuid::uuid4(),
                    'transaction_type' => 'deliveryman_charge'
                ]);
            }
        }

        self::add_order_status_history($request->id, 0, $request->order_status, 'admin');

        $transaction = OrderTransaction::where(['order_id' => $order['id']])->first();
        if (isset($transaction) && $transaction['status'] == 'disburse') {
            return response()->json($request->order_status);
        }

        if ($request->order_status == 'delivered' && $order['seller_id'] != null) {
            OrderManager::wallet_manage_on_order_status_change($order, 'admin');
            OrderDetail::where('order_id', $order->id)->update(
                ['delivery_status'=>'delivered']
            );
        }

        return response()->json($request->order_status);
    }

    public function amount_date_update(Request $request){
        $field_name = $request->field_name;
        $field_val = $request->field_val;
        $user_id = 0;

        $order = Order::find($request->order_id);
        $order->$field_name = $field_val;

        try {
            DB::beginTransaction();

            if($field_name == 'expected_delivery_date'){
                self::add_expected_delivery_date_history($request->order_id, $user_id, $field_val, 'admin');
            }
            $order->save();

            DB::commit();
        }catch(\Exception $ex){
            DB::rollback();
            return response()->json(['status' => false], 403);
        }

        if($field_name == 'expected_delivery_date') {
            $fcm_token = isset($order->delivery_man) ? $order->delivery_man->fcm_token:null;
            $value = Helpers::order_status_update_message($field_name) . " ID: " . $order['id'];
            if(!empty($fcm_token)) {
                try {
                    if ($value != null) {
                        $data = [
                            'title' => translate('order'),
                            'description' => $value,
                            'order_id' => $order['id'],
                            'image' => '',
                            'type'=>'order'
                        ];

                        if ($order->delivery_man_id) {
                            self::add_deliveryman_push_notification($data, $order->delivery_man_id);
                        }
                        Helpers::send_push_notif_to_device($fcm_token, $data);
                    }
                } catch (\Exception $e) {
                    Toastr::warning(translate('push_notification_failed_for_DeliveryMan'));
                }
            }
        }

        return response()->json(['status' => true], 200);
    }

    public function payment_status(Request $request)
    {
        if ($request->ajax()) {
            $order = Order::find($request->id);

            if($order->is_guest=='0' && !isset($order->customer))
            {
                return response()->json(['customer_status'=>0],200);
            }

            $order = Order::find($request->id);
            $order->payment_status = $request->payment_status;
            $order->save();
            $data = $request->payment_status;
            return response()->json($data);
        }
    }

        public function generate_invoice($id)
    {
        $startedAt = microtime(true);
        Log::info('[INVOICE] request_received', [
            'order_id' => $id,
            'admin_id' => auth('admin')->id(),
            'url' => request()->fullUrl(),
            'ip' => request()->ip(),
        ]);

        try {
            $company_phone = BusinessSetting::where('type', 'company_phone')->first()?->value;
            $company_email = BusinessSetting::where('type', 'company_email')->first()?->value;
            $company_name = BusinessSetting::where('type', 'company_name')->first()?->value;
            $company_web_logo = BusinessSetting::where('type', 'company_web_logo')->first()?->value;

            $order = Order::with(['seller', 'shipping', 'details', 'customer'])->where('id', $id)->first();
            if (!$order) {
                Log::error('[INVOICE] order_not_found', ['order_id' => $id]);
                return redirect()->back()->with('error', 'Order not found.');
            }
            if ($order->details->isEmpty()) {
                Log::error('[INVOICE] empty_order_details', ['order_id' => $id]);
                return redirect()->back()->with('error', 'Order details empty.');
            }

            $sellerId = $order->details->first()->seller_id ?? null;
            $seller = $sellerId ? Seller::find($sellerId) : null;

            Log::info('[INVOICE] rendering_invoice_pdf', [
                'order_id' => $id,
                'details_count' => $order->details->count(),
                'seller_id' => $sellerId,
                'seller_found' => (bool) $seller,
            ]);

            $mpdf_view = View::make('admin-views.order.invoice',
                compact('order', 'seller', 'company_phone', 'company_name', 'company_email', 'company_web_logo')
            );

            Helpers::gen_mpdf($mpdf_view, 'order_invoice_', $order->id);

            Log::info('[INVOICE] pdf_streamed', [
                'order_id' => $id,
                'duration_ms' => (int) round((microtime(true) - $startedAt) * 1000),
            ]);
        } catch (\Exception $e) {
            Log::error('[INVOICE] generation_failed', [
                'order_id' => $id,
                'error' => $e->getMessage(),
                'trace' => $e->getTraceAsString(),
            ]);
            return redirect()->back()->with('error', 'Invoice generation failed.');
        }
    }
/*
     *  Digital file upload after sell
     */
    public function digital_file_upload_after_sell(Request $request)
    {
        $request->validate([
            'digital_file_after_sell'    => 'required|mimes:jpg,jpeg,png,gif,zip,pdf'
        ], [
            'digital_file_after_sell.required' => 'Digital file upload after sell is required',
            'digital_file_after_sell.mimes' => 'Digital file upload after sell upload must be a file of type: pdf, zip, jpg, jpeg, png, gif.',
        ]);

        $order_details = OrderDetail::find($request->order_id);
        $order_details->digital_file_after_sell = ImageManager::update('product/digital-product/', $order_details->digital_file_after_sell, $request->digital_file_after_sell->getClientOriginalExtension(), $request->file('digital_file_after_sell'));

        if($order_details->save()){
            Toastr::success(translate('digital_file_upload_successfully'));
        }else{
            Toastr::error(translate('digital_file_upload_failed'));
        }
        return back();
    }

    public function inhouse_order_filter()
    {
        if (session()->has('show_inhouse_orders') && session('show_inhouse_orders') == 1) {
            session()->put('show_inhouse_orders', 0);
        } else {
            session()->put('show_inhouse_orders', 1);
        }
        return back();
    }
public function update_deliver_info(Request $request)
{
    $order = Order::find($request->order_id);

    if (!empty($order->third_party_delivery_tracking_id)) {
    Toastr::warning('Tracking ID already exists. No further action taken.');
    return back();
}

    // Update local delivery info
    $order->delivery_type = 'third_party_delivery';
    $order->delivery_service_name = $request->delivery_service_name;
    $order->third_party_delivery_tracking_id = $request->third_party_delivery_tracking_id;
    $order->delivery_man_id = null;
    $order->deliveryman_charge = 0;
    $order->expected_delivery_date = null;
    $order->save();

    // ✅ Only trigger Steadfast API if delivery_service_name is exactly 'Steadfast'
    if ($request->delivery_service_name === 'Steadfast') {
        try {
            $shipping = json_decode($order->shipping_address_data);

            // Determine COD amount based on payment status
            $codAmount = ($order->payment_status === 'paid') ? 0 : ($order->order_amount ?? 0);

            if (!is_numeric($codAmount)) {
                Log::error('STEADFAST: Invalid COD amount', [
                    'order_id' => $order->id,
                    'cod_amount' => $codAmount
                ]);
                return response()->json([
                    'success' => false,
                    'message' => 'COD amount invalid. Cannot place order to Steadfast.'
                ], 422);
            }

            $payload = [
                'invoice' => 'ORD-' . $order->id,
                'recipient_name' => $shipping->contact_person_name ?? 'Unknown',
                'recipient_phone' => $shipping->phone ?? '01700000000',
                'recipient_address' => $shipping->address ?? 'No address provided',
                'recipient_city' => $shipping->city ?? 'Dhaka',
                'recipient_zip' => $shipping->zip ?? '1200',
                'cod_amount' => (float) $codAmount,
                'note' => 'Placed automatically on Steadfast selection',
                'item_description' => $order->details->pluck('product_name')->implode(', '),
                'delivery_type' => 0
            ];

            Log::info('STEADFAST: Sending order payload', [
                'order_id' => $order->id,
                'payload' => $payload
            ]);

            $response = Http::withHeaders([
                'Api-Key' => env('STEADFAST_API_KEY'),
                'Secret-Key' => env('STEADFAST_SECRET_KEY'),
                'Content-Type' => 'application/json',
            ])->post(env('STEADFAST_API_URL') . '/create_order', $payload);

            $res = $response->json();

            Log::info('STEADFAST: Response received', [
                'order_id' => $order->id,
                'response' => $res
            ]);

            if ($response->successful() && $res['status'] == 200) {
                $order->third_party_delivery_tracking_id = $res['consignment']['tracking_code'] ?? null;
                $order->delivery_service_name = 'placed_to_steadfast';
                $order->save();

                Log::info('STEADFAST: Order placed successfully', [
                    'order_id' => $order->id,
                    'tracking_code' => $res['consignment']['tracking_code'] ?? null
                ]);
            } else {
                Log::error('STEADFAST: Order placement failed', [
                    'order_id' => $order->id,
                    'response' => $res
                ]);

                return response()->json([
                    'success' => false,
                    'message' => $res['message'] ?? 'Failed to create consignment.'
                ], 500);
            }

        } catch (\Exception $e) {
            Log::error('STEADFAST: Exception occurred', [
                'order_id' => $order->id,
                'error' => $e->getMessage()
            ]);

            return response()->json([
                'success' => false,
                'message' => 'API Exception: ' . $e->getMessage()
            ], 500);
        }
    }

    Toastr::success(translate('updated_successfully'));
    return back();
}

    public function bulk_export_data(Request $request, $status)
    {
        $search = $request['search'];
        $filter = $request['filter'];
        $from = $request['from'];
        $to = $request['to'];
        $delivery_man_id = $request['delivery_man_id'];

        if ($status != 'all') {
            $orders = Order::when($filter,function($q) use($filter){
                $q->when($filter == 'all', function($q){
                    return $q;
                })
                    ->when($filter == 'POS', function ($q){
                        $q->whereHas('details', function ($q){
                            $q->where('order_type', 'POS');
                        });
                    })
                    ->when($filter == 'admin' || $filter == 'seller', function($q) use($filter){
                        $q->whereHas('details', function ($query) use ($filter){
                            $query->whereHas('product', function ($query) use ($filter){
                                $query->where('added_by', $filter);
                            });
                        });
                    });
            })
                ->with(['customer'])->where(function($query) use ($status){
                    $query->orWhere('order_status',$status)
                        ->orWhere('payment_status',$status);
                });
        } else {
            $orders = Order::with(['customer'])
                ->when($filter,function($q) use($filter){
                    $q->when($filter == 'all', function($q){
                        return $q;
                    })
                        ->when($filter == 'POS', function ($q){
                            $q->whereHas('details', function ($q){
                                $q->where('order_type', 'POS');
                            });
                        })
                        ->when(($filter == 'admin' || $filter == 'seller'), function($q) use($filter){
                            $q->whereHas('details', function ($query) use ($filter){
                                $query->whereHas('product', function ($query) use ($filter){
                                    $query->where('added_by', $filter);
                                });
                            });
                        });
                });
        }

        $key = $request['search'] ? explode(' ', $request['search']) : '';
        $orders = $orders->when($request->has('search') && $search!=null,function ($q) use ($key) {
                $q->where(function($qq) use ($key){
                    foreach ($key as $value) {
                        $qq->where('id', 'like', "%{$value}%")
                            ->orWhere('order_status', 'like', "%{$value}%")
                            ->orWhere('transaction_ref', 'like', "%{$value}%");
                    }});
            })
            ->when($request->has('delivery_man_id') && $delivery_man_id, function($query) use($delivery_man_id){
                $query->where('delivery_man_id', $delivery_man_id);
            })
            ->when(!empty($from) && !empty($to), function($dateQuery) use($from, $to) {
                $dateQuery->whereDate('created_at', '>=',$from)
                    ->whereDate('created_at', '<=',$to);
            })
            ->when($request->seller_id != 'all' && $request->has('seller_id') && $request->seller_id != 0 ,function($query)use($request){
                return $query->where(['seller_is'=>'seller','seller_id'=>$request->seller_id]);
            })
            ->when($request->seller_id != 'all' && $request->has('seller_id') && $request->seller_id == 0 ,function($query)use($request){
                return $query->where(['seller_is'=>'admin']);
            })
            ->when($request->customer_id != 'all' && $request->has('customer_id') ,function($query)use($request){
                return $query->where('customer_id',$request->customer_id);
            })
            ->when($request->has('date_type')&& $request->date_type == "this_year", function($dateQuery) {
                $current_start_year = date('Y-01-01');
                $current_end_year = date('Y-12-31');
                $dateQuery->whereDate('created_at', '>=',$current_start_year)
                    ->whereDate('created_at', '<=',$current_end_year);
            })
            ->when($request->has('date_type')&& $request->date_type == "this_month", function($dateQuery) {
                $current_month_start = date('Y-m-01');
                $current_month_end = date('Y-m-t');
                $dateQuery->whereDate('created_at', '>=',$current_month_start)
                    ->whereDate('created_at', '<=',$current_month_end);
            })
            ->when($request->has('date_type')&& $request->date_type == "this_week", function($dateQuery) {
                $start_week = Carbon::now()->subDays(7)->startOfWeek()->format('Y-m-d');
                $end_week =Carbon::now()->startOfWeek()->format('Y-m-d');
                $dateQuery->whereDate('created_at', '>=',$start_week)
                ->whereDate('created_at', '<=',$end_week );
            })
            ->when($request->has('date_type')&& $request->date_type == "custom_date" && !empty($from) && !empty($to), function($dateQuery) use($from, $to) {
                $dateQuery->whereDate('created_at', '>=',$from)
                    ->whereDate('created_at', '<=',$to);
            })
            ->orderBy('id', 'DESC')->get();

        if ($orders->count()==0) {
            Toastr::warning(translate('data_is_not_available'));
            return back();
        }

        $storage = array();

        foreach ($orders as $item) {

            $order_amount = $item->order_amount;
            $discount_amount = $item->discount_amount;
            $shipping_cost = $item->shipping_cost;
            $extra_discount = $item->extra_discount;

            $storage[] = [
                'order_id'=>$item->id,
                'Customer Id' => $item->customer_id,
                'Customer Name'=> isset($item->customer) ? $item->customer->f_name. ' '.$item->customer->l_name:'not found',
                'Order Group Id' => $item->order_group_id,
                'Order Status' => $item->order_status,
                'Order Amount' => Helpers::currency_converter($order_amount),
                'Order Type' => $item->order_type,
                'Coupon Code' => $item->coupon_code,
                'Discount Amount' => Helpers::currency_converter($discount_amount),
                'Discount Type' => $item->discount_type,
                'Extra Discount' => Helpers::currency_converter($extra_discount),
                'Extra Discount Type' => $item->extra_discount_type,
                'Payment Status' => $item->payment_status,
                'Payment Method' => $item->payment_method,
                'Transaction_ref' => $item->transaction_ref,
                'Verification Code' => $item->verification_code,
                'Billing Address' => isset($item->billingAddress)? $item->billingAddress->address:'not found',
                'Billing Address Data' => $item->billing_address_data,
                'Shipping Type' => $item->shipping_type,
                'Shipping Address' => isset($item->shippingAddress)? $item->shippingAddress->address:'not found',
                'Shipping Method Id' => $item->shipping_method_id,
                'Shipping Method Name' => isset($item->shipping)? $item->shipping->title:'not found',
                'Shipping Cost' => Helpers::currency_converter($shipping_cost),
                'Seller Id' => $item->seller_id,
                'Seller Name' => isset($item->seller)? $item->seller->f_name. ' '.$item->seller->l_name:'not found',
                'Seller Email'  => isset($item->seller)? $item->seller->email:'not found',
                'Seller Phone'  => isset($item->seller)? $item->seller->phone:'not found',
                'Seller Is' => $item->seller_is,
                'Shipping Address Data' => $item->shipping_address_data,
                'Delivery Type' => $item->delivery_type,
                'Delivery Man Id' => $item->delivery_man_id,
                'Delivery Service Name' => $item->delivery_service_name,
                'Third Party Delivery Tracking Id' => $item->third_party_delivery_tracking_id,
                'Checked' => $item->checked,

            ];
        }

        return (new FastExcel($storage))->download('Order_All_details.xlsx');
    }

    /**
     * Update Address From Order Details (Shipping and Billing)
     */
    public function address_update(Request $request){
        $order = $this->order->find($request->order_id);
        $shipping_address_data = json_decode($order->shipping_address_data, true);
        $billing_address_data = json_decode($order->billing_address_data, true);

        $common_address_data = [
            'contact_person_name' => $request->name,
            'phone' => $request->phone_number,
            'city' => $request->city,
            'zip' => $request->zip,
            'address' => $request->address,
            'latitude' => $request->latitude,
            'longitude' => $request->longitude,
            'updated_at' => now(),
        ];

        if ($request->address_type == 'shipping') {
            $shipping_address_data = array_merge($shipping_address_data, $common_address_data);
        } elseif ($request->address_type == 'billing') {
            $billing_address_data = array_merge($billing_address_data, $common_address_data);
        }
        $update_data = [];

        if ($request->address_type == 'shipping') {
            $update_data['shipping_address_data'] = json_encode($shipping_address_data);
        } elseif ($request->address_type == 'billing') {
            $update_data['billing_address_data'] = json_encode($billing_address_data);
        }

        if (!empty($update_data)) {
            DB::table('orders')->where('id', $request->order_id)->update($update_data);
        }
        Toastr::success(translate('successfully_updated'));
        return back();

    }

    public function get_customers(Request $request){
        $key = explode(' ', $request['q']);
        $all_customer = ['id'=>'all','text'=>'All customer'];
        $data = DB::table('users')
            ->where(function ($q) use ($key) {
                foreach ($key as $value) {
                    $q->orWhere('f_name', 'like', "%{$value}%")
                        ->orWhere('l_name', 'like', "%{$value}%")
                        ->orWhere('phone', 'like', "%{$value}%");
                }
            })
            ->where('id','!=',0)
            ->whereNotNull(['f_name', 'l_name', 'phone'])
            ->limit(20)
            ->get([DB::raw('id,IF(id <> "0", CONCAT(f_name, " ", l_name, " (", phone ,")"),CONCAT(f_name, " ", l_name)) as text')])->toArray();
            array_unshift($data, $all_customer);
        return response()->json($data);

    }

}

