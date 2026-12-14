
@if(!$cod_not_show && $cash_on_delivery['status'])
    <div class="col-sm-6" id="cod-for-cart">
        <div class="card cursor-pointer">
            <div class="card-body __h-100px">
                <form action="{{route('checkout-complete')}}" method="get" class="needs-validation">
                    <input type="hidden" name="payment_method" value="cash_on_delivery">
                    <button class="btn btn-block click-if-alone" type="submit">
                        <img width="150" class="__mt-n-10" src="{{asset('public/assets/front-end/img/cod.png')}}"/>
                    </button>
                </form>
            </div>
        </div>
    </div>
@endif

@if ($digital_payment['status']==1)
    @if(auth('customer')->check() && $wallet_status==1)
        <div class="col-sm-6">
            <div class="card cursor-pointer">
                <div class="card-body __h-100px">
                    <button class="btn btn-block click-if-alone" type="submit"
                        data-toggle="modal" data-target="#wallet_submit_button">
                        <img width="150" class="__mt-n-10"
                            src="{{asset('public/assets/front-end/img/wallet.png')}}"/>
                    </button>
                </div>
            </div>
        </div>
    @endif

    @foreach ($payment_gateways_list as $payment_gateway)
        <div class="col-sm-6">
            <div class="card cursor-pointer">
                <div class="card-body __h-100px overflow-hidden d-flex justify-content-center align-items-center">
                    <form method="post" action="{{ route('customer.web-payment-request') }}">
                        @csrf
                        <input type="hidden" name="user_id" value="{{ auth('customer')->check() ? auth('customer')->user()->id : session('guest_id') }}">
                        <input type="hidden" name="customer_id" value="{{ auth('customer')->check() ? auth('customer')->user()->id : session('guest_id') }}">
                        <input type="hidden" name="payment_method" value="{{ $payment_gateway->key_name }}">
                        <input type="hidden" name="payment_platform" value="web">

                        @if ($payment_gateway->mode == 'live' && isset($payment_gateway->live_values['callback_url']))
                            <input type="hidden" name="callback" value="{{ $payment_gateway->live_values['callback_url'] }}">
                        @elseif ($payment_gateway->mode == 'test' && isset($payment_gateway->test_values['callback_url']))
                            <input type="hidden" name="callback" value="{{ $payment_gateway->test_values['callback_url'] }}">
                        @else
                            <input type="hidden" name="callback" value="">
                        @endif

                        <input type="hidden" name="external_redirect_link" value="{{ url('/').'/web-payment' }}">
                        @php($additional_data = $payment_gateway['additional_data'] != null ? json_decode($payment_gateway['additional_data']) : [])
                        <button class="btn btn-block click-if-alone p-0 h-70" type="submit">
                            <img src="{{asset('storage/app/public/payment_modules/gateway_image')}}/{{$additional_data != null ? $additional_data->gateway_image : ''}}"
                                 class="__inline-55 mt-0 h-100" alt="" onerror="this.src='{{asset('public/assets/front-end/img/img1.jpg')}}'">
                        </button>
                    </form>
                </div>
            </div>
        </div>
    @endforeach
    @if(isset($offline_payment) && $offline_payment['status'])
        <div class="col-sm-6" id="cod-for-cart">
            <div class="card cursor-pointer">
                <div class="card-body __h-100px overflow-hidden d-flex justify-content-center align-items-center">
                    <form action="{{route('offline-payment-checkout-complete')}}" method="get" class="needs-validation">
                        <span class="btn btn-block click-if-alone p-0"
                                data-toggle="modal" data-target="#pay_offline_modal">
                            <img width="150" class="__mt-n-10" src="{{asset('public/assets/front-end/img/pay-offline.png')}}"/>
                        </span>
                    </form>
                </div>
            </div>
        </div>
    @endif
@endif

<script>
    // Update wallet modal values
    @if(auth('customer')->check() && $wallet_status==1)
        $('#wallet_balance').val('{{\App\CPU\Helpers::currency_converter($customer_balance)}}');
        $('#order_amount').val('{{\App\CPU\Helpers::currency_converter($amount)}}');
        $('#remaining_balance').val('{{\App\CPU\Helpers::currency_converter($remain_balance)}}');
        
        @if ($remain_balance < 0)
            $('#insufficient_balance').show();
            $('#wallet_submit_btn').prop('disabled', true);
        @else
            $('#insufficient_balance').hide();
            $('#wallet_submit_btn').prop('disabled', false);
        @endif
    @endif

    // Load offline payment methods
    @if(isset($offline_payment) && $offline_payment['status'])
        $('#pay_offline_method').html('<option value="">{{ translate("select_Payment_Method") }}</option>');
        @foreach ($offline_payment_methods as $method)
            $('#pay_offline_method').append('<option value="{{ $method->id }}">{{ translate("payment_Method") }} : {{ $method->method_name }}</option>');
        @endforeach
    @endif
</script>