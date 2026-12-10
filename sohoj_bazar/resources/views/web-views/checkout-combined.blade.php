
@extends('layouts.front-end.app')

@section('title',translate('checkout'))

@push('css_or_js')
    <link rel="stylesheet" href="{{ asset('public/assets/front-end/css/bootstrap-select.min.css') }}">
    <style>
        .btn-outline {
            border-color: {{$web_config['primary_color']}} ;
        }

        .btn-outline {
            border-color: {{$web_config['primary_color']}}    !important;
        }

        .btn-outline:hover {
            background: {{$web_config['primary_color']}};
        }

        .btn-outline:focus {
            border-color: {{$web_config['primary_color']}}    !important;
        }

        .filter-option{
            display: block;
            width: 100%;
            height: calc(1.5em  1.25rem  2px);
            padding: 0.625rem 1rem;
            font-size: .9375rem;
            font-weight: 400;
            line-height: 1.5;
            color: #4b566b;
            background-color: #fff;
            background-clip: padding-box;
            border: 1px solid #dae1e7;
            border-radius: 0.3125rem;
            box-shadow: 0 0 0 0 transparent;
            transition: border-color 0.2s ease-in-out, box-shadow 0.2s ease-in-out;
        }

        .btn-light  .dropdown-menu{
            transform: none !important;
            top: 41px !important;
        }

        .stripe-button-el {
            display: none !important;
        }

        .razorpay-payment-button {
            display: none !important;
        }

        .step-indicator {
            display: flex;
            justify-content: center;
            margin-bottom: 30px;
        }

        .step {
            display: flex;
            align-items: center;
            color: #6c757d;
        }

        .step.active {
            color: {{$web_config['primary_color']}};
        }

        .step.completed {
            color: #28a745;
        }

        .step-number {
            width: 30px;
            height: 30px;
            border-radius: 50%;
            background: #e9ecef;
            display: flex;
            align-items: center;
            justify-content: center;
            margin-right: 10px;
            font-weight: bold;
        }

        .step.active .step-number {
            background: {{$web_config['primary_color']}};
            color: white;
        }

        .step.completed .step-number {
            background: #28a745;
            color: white;
        }

        .step-line {
            width: 50px;
            height: 2px;
            background: #e9ecef;
            margin: 0 15px;
        }

        .step.completed  .step-line {
            background: #28a745;
        }

        .section-divider {
            border-top: 2px solid #e9ecef;
            margin: 40px 0;
            padding-top: 30px;
        }

        .payment-section {
            margin-top: 40px;
        }

        #payment-section {
            display: none;
        }

        .payment-locked {
            opacity: .55;
            pointer-events: none;
        }

        .checkout-step {
            background: #f8f9fa;
            padding: 20px;
            border-radius: 10px;
            margin-bottom: 20px;
        }
    </style>

    {{--stripe--}}
    <script src="https://js.stripe.com/v3/"></script>
    {{--stripe--}}
@endpush

@section('content')
@php($billing_input_by_customer=\App\CPU\Helpers::get_business_settings('billing_input_by_customer'))
    <div class="container pb-5 mb-2 mb-md-4 rtl __inline-56"
         style="text-align: {{Session::get('direction') === "rtl" ? 'right' : 'left'}};">
        <div class="row">
            <div class="col-md-12 mb-5 pt-5">
                <div class="feature_header">
                    <span>{{ translate('checkout')}}</span>
                </div>
            </div>

            <!-- Step Indicator -->
            <div class="col-12">
                <div class="step-indicator">
                    <div class="step completed">
                        <div class="step-number">1</div>
                        <span>{{ translate('shipping_Address')}}</span>
                    </div>
                    <div class="step-line"></div>
                    <div class="step active" id="payment-step">
                        <div class="step-number">2</div>
                        <span>{{ translate('payment_method')}}</span>
                    </div>
                </div>
            </div>

            <section class="col-lg-8">
                <div class="checkout_details">
                    @php($default_location=\App\CPU\Helpers::get_business_settings('default_location'))
                    <input type="hidden" id="physical_product" name="physical_product" value="{{ $physical_product_view ? 'yes':'no'}}">

                    <!-- SHIPPING ADDRESS SECTION -->
                    <div class="checkout-step">
                        <h3 class="h4 mb-4">{{ translate('shipping')}} {{$billing_input_by_customer==1?translate('and').' '.translate('billing'):' '}} {{translate('address')}}</h3>
                        
                        @if($physical_product_view)
                            <h4 class="h5 pb-3 mb-2">{{ translate('choose_shipping_address')}}</h4>
                            @php($shipping_addresses=\App\Model\ShippingAddress::where(['customer_id'=>auth('customer')->id(), 'is_billing'=>0, 'is_guest'=>0])->get())
                            <form method="post" class="card __card" id="address-form">
                                <div class="card-body p-0">
                                    <ul class="list-group">
                                        @foreach($shipping_addresses as $key=>$address)
                                            <li class="list-group-item __inline-57" onclick="$('#sh-{{$address['id']}}').prop( 'checked', true ); updateSteps();">
                                                <input type="radio" name="shipping_method_id"
                                                       id="sh-{{$address['id']}}"
                                                       value="{{$address['id']}}" {{$key==0?'checked':''}}>
                                                <span class="checkmark"
                                                      style="margin-{{Session::get('direction') === "rtl" ? 'left' : 'right'}}: 10px"></span>
                                                <label class="badge"
                                                       style="background: {{$web_config['primary_color']}}; color:white !important;">{{translate($address['address_type'])}}</label>
                                                <small>
                                                    <i class="fa fa-phone"></i> {{$address['phone']}}
                                                </small>
                                                <hr>
                                                <div class="d-flex">
                                                    <div class="w-0 flex-grow-1 justify-content-between">
                                                        <span>{{ translate('contact_person_name')}}: {{$address['contact_person_name']}}</span><br>
                                                        <span>{{ translate('address')}} : {{$address['address']}}, {{$address['city']}}, {{$address['zip']}}.</span>
                                                    </div>
                                                    <div class="">
                                                        <a href="{{ route('address-edit', ['id' => $address->id]) }}" title="{{ translate('edit_address')}}" class="mt-2"><i class="fa fa-edit fa-lg"></i></a>
                                                    </div>
                                                </div>
                                            </li>
                                        @endforeach
                                        <li class="list-group-item">
                                            <input type="radio" name="shipping_method_id"
                                                   id="sh-0" value="0"
                                                   onclick="openAnotherAddress(); updateSteps();" {{$shipping_addresses->count()==0?'checked':''}}>

                                            <span class="checkmark"
                                                  style="margin-{{Session::get('direction') === "rtl" ? 'left' : 'right'}}: 10px"></span>

                                            <label for="sh-0" class="ml-2" style="cursor: pointer;">
                                                {{ translate('another_address') }}
                                            </label>

                                            <div id="accordion">
                                                <div id="collapseThree"
                                                     class="collapse {{$shipping_addresses->count()==0 ? 'show' : ''}}"
                                                     aria-labelledby="headingThree"
                                                     data-parent="#accordion">
                                                    <div class="card-body">
                                                        <div class="form-group">
                                                            <label for="exampleInputEmail1">{{ translate('contact_person_name') }}
                                                                <span class="text-danger">*</span></label>
                                                            <input type="text" class="form-control"
                                                                   name="contact_person_name" {{$shipping_addresses->count()==0?'required':''}}>
                                                        </div>

                                                        @if(!auth('customer')->check())
                                                        <div class="form-group">
                                                            <label for="exampleInputEmail1">{{ translate('email') }}
                                                                <span class="text-danger">*</span></label>
                                                            <input type="email" class="form-control"
                                                                   name="email" {{$shipping_addresses->count()==0?'required':''}}>
                                                        </div>
                                                        @endif

                                                        <div class="form-group">
                                                            <label for="exampleInputEmail1">{{ translate('phone') }}
                                                                <span class="text-danger">*</span></label>
                                                            <input type="text" class="form-control"
                                                                   name="phone" {{$shipping_addresses->count()==0?'required':''}}>
                                                        </div>

                                                        <div class="form-group d-none">
                                                            <label for="exampleInputPassword1">{{ translate('address_type') }}</label>
                                                            <select class="form-control" name="address_type">
                                                                <option value="permanent">{{ translate('permanent') }}</option>
                                                                <option value="home">{{ translate('home') }}</option>
                                                                <option value="others">{{ translate('others') }}</option>
                                                            </select>
                                                        </div>

                                                        <div class="form-group">
                                                            <label for="exampleInputEmail1">{{ translate('city') }}
                                                                <span class="text-danger">*</span></label>
                                                            <input type="text" class="form-control"
                                                                   name="city" {{$shipping_addresses->count()==0?'required':''}}>
                                                        </div>

                                                        <div class="form-group d-none">
                                                            <label for="exampleInputEmail1">{{ translate('zip_code') }}
                                                                <span class="text-danger">*</span></label>

                                                            @if($zip_restrict_status == 1)
                                                                <select name="zip" class="form-control selectpicker" data-live-search="true" required>
                                                                    @forelse($zip_codes as $code)
                                                                        <option value="{{ $code->zipcode }}" {{ $code->zipcode == '1200' ? 'selected' : '' }}>
                                                                            {{ $code->zipcode }}
                                                                        </option>
                                                                    @empty
                                                                        <option value="">{{ translate('no_zip_to_deliver') }}</option>
                                                                    @endforelse
                                                                </select>
                                                            @else
                                                                <input type="text" class="form-control" name="zip"
                                                                       value="1200" {{$shipping_addresses->count()==0?'required':''}}>
                                                            @endif
                                                        </div>

                                                        <div class="form-group d-none">
                                                            <label for="exampleInputEmail1">{{ translate('country') }}
                                                                <span class="text-danger">*</span></label>
                                                            <select name="country" class="form-control selectpicker" data-live-search="true" required>
                                                                @forelse($countries as $country)
                                                                    <option value="{{ $country['name'] }}">{{ $country['name'] }}</option>
                                                                @empty
                                                                    <option value="">{{ translate('no_country_to_deliver') }}</option>
                                                                @endforelse
                                                            </select>
                                                        </div>

                                                        <div class="form-group">
                                                            <label for="exampleInputEmail1">{{ translate('address') }}
                                                                <span class="text-danger">*</span></label>
                                                            <textarea class="form-control" id="address"
                                                                      name="address" {{$shipping_addresses->count()==0?'required':''}}></textarea>
                                                        </div>

                                                        <div class="form-group">
                                                            <input id="pac-input" class="controls rounded __inline-46"
                                                                   title="{{translate('search_your_location_here')}}"
                                                                   type="text" placeholder="{{translate('search_here')}}"/>
                                                            <div class="__h-200px" id="location_map_canvas"></div>
                                                        </div>

                                                        @if(auth('customer')->check())
                                                        <div class="form-check"
                                                             style="padding-{{Session::get('direction') === "rtl" ? 'right' : 'left'}}: 1.25rem;">
                                                            <input type="checkbox" name="save_address" class="form-check-input"
                                                                   id="exampleCheck1">
                                                            <label class="form-check-label" for="exampleCheck1"
                                                                   style="padding-{{Session::get('direction') === "rtl" ? 'right' : 'left'}}: 1.09rem">
                                                                {{ translate('save_this_address') }}
                                                            </label>
                                                        </div>
                                                        @endif

                                                        <input type="hidden" id="latitude"
                                                               name="latitude" class="form-control d-inline"
                                                               placeholder="{{ translate('ex') }} : -94.22213"
                                                               value="{{ $default_location ? $default_location['lat'] : 0 }}" required readonly>

                                                        <input type="hidden" id="longitude"
                                                               name="longitude" class="form-control"
                                                               placeholder="{{ translate('ex') }} : 103.344322"
                                                               value="{{ $default_location ? $default_location['lng'] : 0 }}" required readonly>
                                                    </div>
                                                </div>
                                            </div>
                                        </li>
                                    </ul>
                                </div>
                            </form>
                        @endif

                        <!-- Billing Address Section -->
                        <div style="display: {{$billing_input_by_customer?'':'none'}}">
                            <h4 class="h5 pb-3 mb-2 mt-4">{{ translate('choose_billing_address')}}</h4>

                            @php($billing_addresses=\App\Model\ShippingAddress::where(['customer_id'=>auth('customer')->id(), 'is_billing'=>1, 'is_guest'=>'0'])->get())
                            @if($physical_product_view)
                                <div class="form-check mb-2"
                                    style="padding-{{Session::get('direction') === "rtl" ? 'right' : 'left'}}: 1.25rem;">
                                    <input type="checkbox" id="same_as_shipping_address" onclick="hide_billingAddress()"
                                        name="same_as_shipping_address" class="form-check-input" {{$billing_input_by_customer==1?'':'checked'}}>
                                    <label class="form-check-label" for="same_as_shipping_address"
                                        style="padding-{{Session::get('direction') === "rtl" ? 'right' : 'left'}}: 1.09rem">
                                        {{ translate('same_as_shipping_address')}}
                                    </label>
                                </div>
                            @endif

                            <form method="post" class="card __card" id="billing-address-form">
                                <div id="hide_billing_address" class="card-body p-0">
                                    <ul class="list-group">
                                        @foreach($billing_addresses as $key=>$address)
                                            <li class="list-group-item __inline-57" onclick="$('#bh-{{$address['id']}}').prop( 'checked', true )">
                                                <input type="radio" name="billing_method_id"
                                                    id="bh-{{$address['id']}}"
                                                    value="{{$address['id']}}">
                                                <span class="checkmark"
                                                    style="margin-{{Session::get('direction') === "rtl" ? 'left' : 'right'}}: 10px"></span>
                                                <label class="badge"
                                                    style="background: {{$web_config['primary_color']}}; color:white !important;">{{$address['address_type']}}</label>
                                                <small>
                                                    <i class="fa fa-phone"></i> {{$address['phone']}}
                                                </small>
                                                <hr>
                                                <div class="d-flex">
                                                    <div class="w-0 flex-grow-1 justify-content-between">
                                                        <span>{{ translate('contact_person_name')}}: {{$address['contact_person_name']}}</span><br>
                                                        <span>{{ translate('address')}} : {{$address['address']}}, {{$address['city']}}, {{$address['zip']}}.</span>
                                                    </div>
                                                    <div>
                                                        <a href="{{ route('address-edit', ['id' => $address->id]) }}" title="Edit Address" class="mt-2"><i class="fa fa-edit fa-lg"></i></a>
                                                    </div>
                                                </div>
                                            </li>
                                        @endforeach
                                        <li class="list-group-item" onclick="billingAddress()">
                                            <input type="radio" name="billing_method_id"
                                                id="bh-0" value="0" data-toggle="collapse"
                                                data-target="#billing_model" checked>
                                            <span class="checkmark"
                                                style="margin-{{Session::get('direction') === "rtl" ? 'left' : 'right'}}: 10px"></span>

                                            <button type="button" class="btn btn-outline" data-toggle="collapse"
                                                    data-target="#billing_model">{{ translate('another_address')}}
                                            </button>
                                            <div id="accordion">
                                                <div id="billing_model"
                                                    class="collapse {{$billing_addresses->count()==0?'show':''}}"
                                                    aria-labelledby="headingThree"
                                                    data-parent="#accordion">
                                                    <!-- Billing form fields here - same as original -->
                                                    <div class="card-body">
                                                        <div class="form-group">
                                                            <label for="exampleInputEmail1">{{ translate('contact_person_name')}}
                                                                <span class="text-danger">*</span></label>
                                                            <input type="text" class="form-control"
                                                                name="billing_contact_person_name" {{$billing_addresses->count()==0?'required':''}}>
                                                        </div>
                                                        @if(!auth('customer')->check())
                                                            <div class="form-group">
                                                                <label for="exampleInputEmail1">{{ translate('email')}}
                                                                    <span class="text-danger">*</span></label>
                                                                <input type="text" class="form-control"
                                                                       name="billing_contact_email" {{$billing_addresses->count()==0?'required':''}}>
                                                            </div>
                                                        @endif
                                                        <div class="form-group">
                                                            <label for="exampleInputEmail1">{{ translate('phone')}}
                                                                <span class="text-danger">*</span></label>
                                                            <input type="text" class="form-control"
                                                                name="billing_phone" {{$billing_addresses->count()==0?'required':''}}>
                                                        </div>
                                                        <div class="form-group">
                                                            <label for="exampleInputPassword1">{{ translate('address_type')}}</label>
                                                            <select class="form-control" name="billing_address_type">
                                                                <option value="permanent">{{ translate('permanent')}}</option>
                                                                <option value="home">{{ translate('home')}}</option>
                                                                <option value="others">{{ translate('others')}}</option>
                                                            </select>
                                                        </div>

                                                        <div class="form-group">
                                                            <label for="exampleInputEmail1">{{ translate('city')}}<span
                                                                    class="text-danger">*</span></label>
                                                            <input type="text" class="form-control"
                                                                name="billing_city" {{$billing_addresses->count()==0?'required':''}}>
                                                        </div>

                                                        <div class="form-group">
                                                            <label for="exampleInputEmail1">{{ translate('zip_code')}}
                                                                <span class="text-danger">*</span></label>
                                                            @if($zip_restrict_status)
                                                                <select name="billing_zip" id="" class="form-control selectpicker" data-live-search="true">
                                                                    @foreach($zip_codes as $code)
                                                                        <option value="{{ $code->zipcode }}">{{ $code->zipcode }}</option>
                                                                    @endforeach
                                                                </select>
                                                            @else
                                                                <input type="text" class="form-control"
                                                                       name="billing_zip" {{$billing_addresses->count()==0?'required':''}}>
                                                            @endif
                                                        </div>

                                                        <div class="form-group">
                                                            <label for="exampleInputEmail1">{{ translate('country')}}
                                                                <span style="color: red">*</span></label>
                                                            <select name="billing_country" id="" class="form-control selectpicker" data-live-search="true">
                                                                @foreach($countries as $country)
                                                                    <option value="{{ $country['name'] }}">{{ $country['name'] }}</option>
                                                                @endforeach
                                                            </select>
                                                        </div>

                                                        <div class="form-group">
                                                            <label for="exampleInputEmail1">{{ translate('address')}}<span
                                                                    class="text-danger">*</span></label>
                                                            <textarea class="form-control" id="billing_address"
                                                                    type="billing_text"
                                                                    name="billing_address" {{$billing_addresses->count()==0?'required':''}}></textarea>
                                                        </div>

                                                        <div class="form-group">
                                                            <input id="pac-input-billing" class="controls rounded __inline-46"
                                                                title="{{translate('search_your_location_here')}}"
                                                                type="text"
                                                                placeholder="{{translate('search_here')}}"/>
                                                            <div class="__h-200px" id="location_map_canvas_billing"></div>
                                                        </div>

                                                        @if(auth('customer')->check())
                                                            <div class="form-check" style="padding-{{Session::get('direction') === "rtl" ? 'right' : 'left'}}: 1.25rem;">
                                                                <input type="checkbox" name="save_address_billing" class="form-check-input"
                                                                    id="save_address_billing">
                                                                <label class="form-check-label" for="save_address_billing" style="padding-{{Session::get('direction') === "rtl" ? 'right' : 'left'}}: 1.09rem">
                                                                    {{ translate('save_this_address')}}
                                                                </label>
                                                            </div>
                                                        @endif

                                                        <input type="hidden" id="billing_latitude"
                                                            name="billing_latitude" class="form-control d-inline"
                                                            placeholder="{{ translate('ex')}} : -94.22213"
                                                            value="{{$default_location?$default_location['lat']:0}}" required readonly>
                                                        <input type="hidden"
                                                            name="billing_longitude" class="form-control"
                                                            placeholder="{{ translate('ex')}} : 103.344322" id="billing_longitude"
                                                            value="{{$default_location?$default_location['lng']:0}}" required readonly>
                                                    </div>
                                                </div>
                                            </div>
                                        </li>
                                    </ul>
                                </div>
                            </form>
                        </div>
                    </div>

                    <!-- PAYMENT SECTION -->
                    <div class="section-divider payment-locked" id="payment-section">
                        <div class="checkout-step">
                            <h3 class="h4 mb-4">{{ translate('payment_method')}}</h3>
                            
                            <!-- Policy Agreement -->
                            <div class="form-check mt-4 mb-5 p-4 border rounded bg-light shadow-sm d-flex align-items-start gap-3">
                                <div class="pt-1">
                                    <input class="form-check-input" type="checkbox" id="agree_policy" required checked
                                        style="transform: scale(1.4); margin-top: 5px;">
                                </div>
                                <label class="form-check-label text-dark" for="agree_policy" style="font-size: 16px; line-height: 1.8;">
                                    আমি সম্মত হচ্ছি 
                                    <a href="{{ route('privacy-policy') }}" target="_blank" class="text-primary text-decoration-underline">প্রাইভেসি পলিসি</a>,
                                    <a href="{{ route('refund-policy') }}" target="_blank" class="text-primary text-decoration-underline">রিফান্ড পলিসি</a>,
                                    <a href="{{ route('return-policy') }}" target="_blank" class="text-primary text-decoration-underline">রিটার্ন পলিসি</a>
                                    এবং
                                    <a href="{{ route('terms') }}" target="_blank" class="text-primary text-decoration-underline">শর্তাবলী ও নিয়মাবলী</a> এর সাথে।
                                </label>
                            </div>

                            <!-- Payment Methods -->
                            <div class="row g-3">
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
                            </div>
                        </div>
                    </div>

                    <!-- Navigation -->
                    <div class="row mt-3">
                        <div class="col-6">
                            <a class="btn btn-secondary btn-block" href="{{route('shop-cart')}}">
                                <i class="czi-arrow-{{Session::get('direction') === "rtl" ? 'right' : 'left'}} mt-sm-0 mx-1"></i>
                                <span class="d-none d-sm-inline">{{ translate('shop_cart')}}</span>
                                <span class="d-inline d-sm-none">{{ translate('shop_cart')}}</span>
                            </a>
                        </div>
                        <div class="col-6">
                            <button class="btn btn--primary btn-block" onclick="proceed_to_checkout()">
                                <span class="d-none d-sm-inline">{{ translate('continue_to_payment')}}</span>
                                <span class="d-inline d-sm-none">{{ translate('continue')}}</span>
                                <i class="czi-arrow-{{Session::get('direction') === "rtl" ? 'left' : 'right'}} mt-sm-0 mx-1"></i>
                            </button>
                        </div>
                    </div>
                </div>
            </section>

            <!-- Order Summary Sidebar -->
            @include('web-views.partials._order-summary')
        </div>
    </div>

    <!-- Wallet Modal -->
    @if(auth('customer')->check() && $wallet_status==1)
      <div class="modal fade" id="wallet_submit_button" aria-labelledby="exampleModalLongTitle" aria-hidden="true">
        <div class="modal-dialog" role="document">
          <div class="modal-content">
            <div class="modal-header">
              <h5 class="modal-title" id="exampleModalLongTitle">{{ translate('wallet_payment')}}</h5>
              <button type="button" class="close" data-dismiss="modal" aria-label="Close">
                <span aria-hidden="true">&times;</span>
              </button>
            </div>
            @php($customer_balance = auth('customer')->user()->wallet_balance)
            @php($remain_balance = $customer_balance - $amount)
            <form action="{{route('checkout-complete-wallet')}}" method="get" class="needs-validation">
                @csrf
                <div class="modal-body">
                    <div class="form-row">
                        <div class="form-group col-12">
                            <label for="">{{ translate('your_current_balance')}}</label>
                            <input class="form-control" type="text" value="{{\App\CPU\Helpers::currency_converter($customer_balance)}}" readonly>
                        </div>
                    </div>

                    <div class="form-row">
                        <div class="form-group col-12">
                            <label for="">{{ translate('order_amount')}}</label>
                            <input class="form-control" type="text" value="{{\App\CPU\Helpers::currency_converter($amount)}}" readonly>
                        </div>
                    </div>
                    <div class="form-row">
                        <div class="form-group col-12">
                            <label for="">{{ translate('remaining_balance')}}</label>
                            <input class="form-control" type="text" value="{{\App\CPU\Helpers::currency_converter($remain_balance)}}" readonly>
                            @if ($remain_balance<0)
                            <label class="__color-crimson">{{ translate('you_do_not_have_sufficient_balance_for_pay_this_order!!')}}</label>
                            @endif
                        </div>
                    </div>
                </div>
                <div class="modal-footer">
                <button type="button" class="btn btn-secondary" data-dismiss="modal">{{ translate('close')}}</button>
                <button type="submit" class="btn btn--primary" {{$remain_balance>0? '':'disabled'}}>{{ translate('submit')}}</button>
                </div>
            </form>
          </div>
        </div>
      </div>
    @endif

    <!-- Offline Payment Modal -->
    <div class="modal fade" id="pay_offline_modal" aria-labelledby="exampleModalLongTitle" aria-hidden="true">
        <div class="modal-dialog modal-lg" role="document">
            <div class="modal-content">
                <div class="modal-header border-0">
                    <button type="button" class="close" data-dismiss="modal" aria-label="Close">
                        <span aria-hidden="true">&times;</span>
                    </button>
                </div>
                <form action="{{route('offline-payment-checkout-complete')}}" method="post" class="needs-validation">
                    @csrf
                    <div class="modal-body">
                        <div class="text-center px-5">
                            <img src="{{ asset('public/assets/front-end/img/offline-payments.png') }}" alt="">
                            <p class="py-2">
                                {{ translate('pay_your_bill_using_any_of_the_payment_method_below_and_input_the_required_information_in_the_form') }}
                            </p>
                        </div>

                        <div class="">
                            <select class="form-control" id="pay_offline_method" name="payment_by" required>
                                <option value="">{{ translate('select_Payment_Method') }}</option>
                                @foreach ($offline_payment_methods as $method)
                                <option value="{{ $method->id }}">{{ translate('payment_Method') }} :
                                    {{ $method->method_name }}</option>
                                @endforeach
                            </select>
                        </div>

                        <div class="" id="method-filed__div">
                            <div class="text-center py-5">
                                <img class="pt-5"
                                    src="{{ asset('public/assets/front-end/img/offline-payments-vectors.png') }}" alt="">
                                <p class="py-2 pb-5 text-muted">{{ translate('select_a_payment_method first') }}</p>
                            </div>
                        </div>
                    </div>
                </form>
            </div>
        </div>
    </div>
@endsection

@push('script')
    <script src="{{ asset('public/assets/front-end/js/bootstrap-select.min.js') }}"></script>

    <script>
        function updateSteps() {
            // This function can be used to update step indicators
        }

        function anotherAddress() {
            $('#sh-0').prop('checked', true);
            $("#collapseThree").collapse();
        }

        function billingAddress() {
            $('#bh-0').prop('checked', true);
            $("#billing_model").collapse();
        }

        function openAnotherAddress() {
            $('.collapse').collapse('hide');
            $('#collapseThree').collapse('show');
        }

        function hide_billingAddress() {
            let check_same_as_shippping = $('#same_as_shipping_address').is(":checked");
            if (check_same_as_shippping) {
                $('#hide_billing_address').hide();
            } else {
                $('#hide_billing_address').show();
            }
        }

        function mapsShopping() {
            try {
                initAutocomplete();
            } catch (error) {
            }
            try {
                initAutocompleteBilling();
            } catch (error) {
            }
        }

        let checkoutAddressReady = {{ $physical_product_view ? 'false' : 'true' }};

        // Combined checkout function
        function proceed_to_checkout() {
            // Check policy agreement first
            if (!$('#agree_policy').is(':checked')) {
                alert("আপনি আমাদের নীতিমালাগুলোতে সম্মতি না দিলে অর্ডার সম্পূর্ণ করা যাবে না।");
                return false;
            }

            let physical_product = $('#physical_product').val();

            if (physical_product !== 'yes') {
                checkoutAddressReady = true;
                $('#payment-section').removeClass('payment-locked').slideDown(250);
                $('#address-step').removeClass('active').addClass('completed');
                $('#payment-step').addClass('active');

                setTimeout(function () {
                    $('html, body').animate({
                        scrollTop: $('#payment-section').offset().top - 90
                    }, 350);
                }, 100);

                return false;
            }

            if(physical_product === 'yes') {
                var billing_addresss_same_shipping = $('#same_as_shipping_address').is(":checked");

                let allAreFilled = true;
                document.getElementById("address-form").querySelectorAll("[required]").forEach(function (i) {
                    if (!allAreFilled) return;
                    if (!i.value) allAreFilled = false;
                    if (i.type === "radio") {
                        let radioValueCheck = false;
                        document.getElementById("address-form").querySelectorAll(`[name=${i.name}]`).forEach(function (r) {
                            if (r.checked) radioValueCheck = true;
                        });
                        allAreFilled = radioValueCheck;
                    }
                });

                let allAreFilled_shipping = true;

                if (billing_addresss_same_shipping != true) {
                    document.getElementById("billing-address-form").querySelectorAll("[required]").forEach(function (i) {
                        if (!allAreFilled_shipping) return;
                        if (!i.value) allAreFilled_shipping = false;
                        if (i.type === "radio") {
                            let radioValueCheck = false;
                            document.getElementById("billing-address-form").querySelectorAll(`[name=${i.name}]`).forEach(function (r) {
                                if (r.checked) radioValueCheck = true;
                            });
                            allAreFilled_shipping = radioValueCheck;
                        }
                    });
                }

                if (!allAreFilled || !allAreFilled_shipping) {
                    alert("Please fill all required address fields");
                    return false;
                }
            } else {
                var billing_addresss_same_shipping = false;
            }

            $.ajaxSetup({
                headers: {
                    'X-CSRF-TOKEN': $('meta[name="csrf-token"]').attr('content')
                }
            });

            $.post({
                url: '{{route('customer.choose-shipping-address')}}',
                data: {
                    physical_product: physical_product,
                    shipping: physical_product === 'yes' ? $('#address-form').serialize() : null,
                    billing: $('#billing-address-form').serialize(),
                    billing_addresss_same_shipping: billing_addresss_same_shipping
                },
                beforeSend: function () {
                    $('#loading').show();
                },
                success: function (data) {
                    if (data.errors) {
                        for (var i = 0; i < data.errors.length; i) {
                            toastr.error(data.errors[i].message, {
                                CloseButton: true,
                                ProgressBar: true
                            });
                        }
                    } else {
                        checkoutAddressReady = true;
                        $('#payment-section').removeClass('payment-locked').slideDown(250);
                        $('#payment-step').removeClass('active').addClass('completed');
                        toastr.success('{{ translate('address_saved_successfully') }}', {
                            CloseButton: true,
                            ProgressBar: true
                        });

                        setTimeout(function () {
                            $('html, body').animate({
                                scrollTop: $('#payment-section').offset().top - 90
                            }, 350);
                        }, 100);
                    }
                },
                complete: function () {
                    $('#loading').hide();
                },
                error: function (data) {
                    let error_msg = data.responseJSON.errors;
                    toastr.error(error_msg, {
                        CloseButton: true,
                        ProgressBar: true
                    });
                }
            });
        }

        // Payment method selection with policy check
        $(document).on('submit', 'form', function (e) {
            if ($(this).find('.click-if-alone').length > 0) {
                if (!checkoutAddressReady) {
                    e.preventDefault();
                    toastr.info('{{ translate('please_save_address_first') }}', {
                        CloseButton: true,
                        ProgressBar: true
                    });
                    proceed_to_checkout();
                    return false;
                }

                if (!$('#agree_policy').is(':checked')) {
                    e.preventDefault();
                    alert("আপনি আমাদের নীতিমালাগুলোতে সম্মতি না দিলে অর্ডার সম্পূর্ণ করা যাবে না।");
                    return false;
                }
            }
        });

        // Auto submit if only 1 payment method
        function click_if_alone() {
            if (!checkoutAddressReady) {
                return;
            }

            let total = $('.checkout_details .click-if-alone').length;
            if (Number.parseInt(total) < 2) {
                if ($('#agree_policy').is(':checked')) {
                    setTimeout(() => {
                        $('.click-if-alone').click();
                        $('.checkout_details').html('<h1>Redirecting to the payment......</h1>');
                    }, 1000);
                }
            }
        }

        // Offline payment method
        $('#pay_offline_method').on('change', function () {
            pay_offline_method_field(this.value);
        });

        function pay_offline_method_field(method_id) {
            $.ajaxSetup({
                headers: {
                    'X-CSRF-TOKEN': $('meta[name="csrf-token"]').attr('content')
                }
            });
            $.ajax({
                url: "{{ route('pay-offline-method-list') }}?method_id=" + method_id,
                type: 'get',
                success: function (response) {
                    $("#method-filed__div").html(response.methodHtml);
                },
                error: function () {
                    console.error("Offline method fetch failed");
                }
            });
        }

        // Stripe & Razorpay hide
        setTimeout(function () {
            $('.stripe-button-el').hide();
            $('.razorpay-payment-button').hide();
        }, 10);

        $(document).ready(function() {
            if ($('#physical_product').val() === 'yes') {
                $('#payment-section').hide();
            } else {
                $('#payment-section').removeClass('payment-locked').show();
                $('#address-step').removeClass('active').addClass('completed');
                $('#payment-step').addClass('active');
            }
        });

        $(document).on("keydown", "input", function (e) {
            if (e.which == 13) e.preventDefault();
        });
    </script>

    <!-- Google Maps Scripts (same as original) -->
    <script src="https://maps.googleapis.com/maps/api/js?key={{\App\CPU\Helpers::get_business_settings('map_api_key')}}&callback=mapsShopping&libraries=places&v=3.49" defer></script>
    
    <script>
        function initAutocomplete() {
            var myLatLng = {
                lat: {{$default_location?$default_location['lat']:'-33.8688'}},
                lng: {{$default_location?$default_location['lng']:'151.2195'}}
            };

            const map = new google.maps.Map(document.getElementById("location_map_canvas"), {
                center: {
                    lat: {{$default_location?$default_location['lat']:'-33.8688'}},
                    lng: {{$default_location?$default_location['lng']:'151.2195'}}
                },
                zoom: 13,
                mapTypeId: "roadmap",
            });

            var marker = new google.maps.Marker({
                position: myLatLng,
                map: map,
            });

            marker.setMap(map);
            var geocoder = geocoder = new google.maps.Geocoder();
            google.maps.event.addListener(map, 'click', function (mapsMouseEvent) {
                var coordinates = JSON.stringify(mapsMouseEvent.latLng.toJSON(), null, 2);
                var coordinates = JSON.parse(coordinates);
                var latlng = new google.maps.LatLng(coordinates['lat'], coordinates['lng']);
                marker.setPosition(latlng);
                map.panTo(latlng);

                document.getElementById('latitude').value = coordinates['lat'];
                document.getElementById('longitude').value = coordinates['lng'];

                geocoder.geocode({'latLng': latlng}, function (results, status) {
                    if (status == google.maps.GeocoderStatus.OK) {
                        if (results[1]) {
                            document.getElementById('address').value = results[1].formatted_address;
                            console.log(results[1].formatted_address);
                        }
                    }
                });
            });

            const input = document.getElementById("pac-input");
            const searchBox = new google.maps.places.SearchBox(input);
            map.controls[google.maps.ControlPosition.TOP_CENTER].push(input);
            
            map.addListener("bounds_changed", () => {
                searchBox.setBounds(map.getBounds());
            });
            let markers = [];
            
            searchBox.addListener("places_changed", () => {
                const places = searchBox.getPlaces();

                if (places.length == 0) {
                    return;
                }
                
                markers.forEach((marker) => {
                    marker.setMap(null);
                });
                markers = [];
                
                const bounds = new google.maps.LatLngBounds();
                places.forEach((place) => {
                    if (!place.geometry || !place.geometry.location) {
                        console.log("Returned place contains no geometry");
                        return;
                    }
                    var mrkr = new google.maps.Marker({
                        map,
                        title: place.name,
                        position: place.geometry.location,
                    });

                    google.maps.event.addListener(mrkr, "click", function (event) {
                        document.getElementById('latitude').value = this.position.lat();
                        document.getElementById('longitude').value = this.position.lng();
                    });

                    markers.push(mrkr);

                    if (place.geometry.viewport) {
                        bounds.union(place.geometry.viewport);
                    } else {
                        bounds.extend(place.geometry.location);
                    }
                });
                map.fitBounds(bounds);
            });
        };

        function initAutocompleteBilling() {
            var myLatLng = {
                lat: {{$default_location?$default_location['lat']:'-33.8688'}},
                lng: {{$default_location?$default_location['lng']:'151.2195'}}
            };

            const map = new google.maps.Map(document.getElementById("location_map_canvas_billing"), {
                center: {
                    lat: {{$default_location?$default_location['lat']:'-33.8688'}},
                    lng: {{$default_location?$default_location['lng']:'151.2195'}}
                },
                zoom: 13,
                mapTypeId: "roadmap",
            });

            var marker = new google.maps.Marker({
                position: myLatLng,
                map: map,
            });

            marker.setMap(map);
            var geocoder = geocoder = new google.maps.Geocoder();
            google.maps.event.addListener(map, 'click', function (mapsMouseEvent) {
                var coordinates = JSON.stringify(mapsMouseEvent.latLng.toJSON(), null, 2);
                var coordinates = JSON.parse(coordinates);
                var latlng = new google.maps.LatLng(coordinates['lat'], coordinates['lng']);
                marker.setPosition(latlng);
                map.panTo(latlng);

                document.getElementById('billing_latitude').value = coordinates['lat'];
                document.getElementById('billing_longitude').value = coordinates['lng'];

                geocoder.geocode({'latLng': latlng}, function (results, status) {
                    if (status == google.maps.GeocoderStatus.OK) {
                        if (results[1]) {
                            document.getElementById('billing_address').value = results[1].formatted_address;
                            console.log(results[1].formatted_address);
                        }
                    }
                });
            });

            const input = document.getElementById("pac-input-billing");
            const searchBox = new google.maps.places.SearchBox(input);
            map.controls[google.maps.ControlPosition.TOP_CENTER].push(input);
            
            map.addListener("bounds_changed", () => {
                searchBox.setBounds(map.getBounds());
            });
            let markers = [];
            
            searchBox.addListener("places_changed", () => {
                const places = searchBox.getPlaces();

                if (places.length == 0) {
                    return;
                }
                
                markers.forEach((marker) => {
                    marker.setMap(null);
                });
                markers = [];
                
                const bounds = new google.maps.LatLngBounds();
                places.forEach((place) => {
                    if (!place.geometry || !place.geometry.location) {
                        console.log("Returned place contains no geometry");
                        return;
                    }
                    var mrkr = new google.maps.Marker({
                        map,
                        title: place.name,
                        position: place.geometry.location,
                    });

                    google.maps.event.addListener(mrkr, "click", function (event) {
                        document.getElementById('billing_latitude').value = this.position.lat();
                        document.getElementById('billing_longitude').value = this.position.lng();
                    });

                    markers.push(mrkr);

                    if (place.geometry.viewport) {
                        bounds.union(place.geometry.viewport);
                    } else {
                        bounds.extend(place.geometry.location);
                    }
                });
                map.fitBounds(bounds);
            });
        };

        $(document).on('ready', function () {
            initAutocomplete();
            initAutocompleteBilling();
        });
    </script>
@endpush
