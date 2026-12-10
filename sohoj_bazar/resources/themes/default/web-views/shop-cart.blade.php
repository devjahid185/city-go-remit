
@extends('layouts.front-end.app')

@section('title','আমার শপিং কার্ট')

@push('css_or_js')
    <meta property="og:image" content="{{asset('storage/app/public/company')}}/{{$web_config['web_logo']->value}}"/>
    <meta property="og:title" content="{{$web_config['name']->value}} "/>
    <meta property="og:url" content="{{env('APP_URL')}}">
    <meta property="og:description" content="{{ substr(strip_tags(str_replace('&nbsp;', ' ', $web_config['about']->value)),0,160) }}">

    <meta property="twitter:card" content="{{asset('storage/app/public/company')}}/{{$web_config['web_logo']->value}}"/>
    <meta property="twitter:title" content="{{$web_config['name']->value}}"/>
    <meta property="twitter:url" content="{{env('APP_URL')}}">
    <meta property="twitter:description" content="{{ substr(strip_tags(str_replace('&nbsp;', ' ', $web_config['about']->value)),0,160) }}">
    <link rel="preconnect" href="https://fonts.googleapis.com">
    <link rel="preconnect" href="https://fonts.gstatic.com" crossorigin>
    <link href="https://fonts.googleapis.com/css2?family=Hind+Siliguri:wght@400;500;600;700;800&display=swap" rel="stylesheet">
    <link rel="stylesheet" href="{{asset('public/assets/front-end')}}/css/shop-cart.css"/>
    <link rel="stylesheet" href="{{ asset('public/assets/front-end/css/bootstrap-select.min.css') }}">
    <style>
        :root {
            --sb-primary: {{$web_config['primary_color']}};
            --sb-green: #0f8a5f;
            --sb-red: #e83f35;
            --sb-ink: #17212b;
            --sb-muted: #667085;
            --sb-soft: #f4f8f6;
            --sb-border: #e5ece8;
            --sb-shadow: 0 18px 45px rgba(16, 24, 40, .08);
        }

        .sb-cart-page {
            font-family: 'Hind Siliguri', sans-serif;
            background:
                radial-gradient(circle at top left, rgba(15, 138, 95, .12), transparent 32%),
                linear-gradient(180deg, #f7fbf8 0%, #ffffff 42%, #f8faf9 100%);
            border-radius: 28px;
            padding: 18px;
        }

        .sb-cart-page *,
        .sb-cart-page input,
        .sb-cart-page textarea,
        .sb-cart-page select,
        .sb-cart-page button {
            font-family: 'Hind Siliguri', sans-serif !important;
        }

        .sb-cart-hero {
            position: relative;
            overflow: hidden;
            border-radius: 28px;
            padding: 28px;
            margin-bottom: 22px;
            background:
                linear-gradient(135deg, rgba(15, 138, 95, .96), rgba(5, 93, 65, .96)),
                url("{{ asset('public/assets/front-end/img/footer-bg.png') }}");
            color: #fff;
            box-shadow: var(--sb-shadow);
        }

        .sb-cart-hero::after {
            content: "";
            position: absolute;
            width: 180px;
            height: 180px;
            right: -55px;
            top: -55px;
            border-radius: 50%;
            background: rgba(255, 255, 255, .13);
        }

        .sb-cart-kicker {
            display: inline-flex;
            align-items: center;
            gap: 8px;
            padding: 8px 13px;
            border-radius: 999px;
            background: rgba(255, 255, 255, .14);
            font-weight: 700;
            font-size: 13px;
            margin-bottom: 14px;
        }

        .sb-cart-title {
            color: #fff;
            font-size: 32px;
            line-height: 1.25;
            font-weight: 800;
            margin-bottom: 8px;
        }

        .sb-cart-subtitle {
            color: rgba(255, 255, 255, .82);
            font-size: 15px;
            max-width: 680px;
            margin: 0;
        }

        .sb-trust-row {
            display: grid;
            grid-template-columns: repeat(3, minmax(0, 1fr));
            gap: 12px;
            margin-bottom: 22px;
        }

        .sb-trust-card {
            background: #fff;
            border: 1px solid var(--sb-border);
            border-radius: 18px;
            padding: 14px 16px;
            box-shadow: 0 10px 30px rgba(16, 24, 40, .05);
            display: flex;
            gap: 12px;
            align-items: center;
        }

        .sb-trust-card i {
            width: 38px;
            height: 38px;
            border-radius: 14px;
            display: inline-flex;
            align-items: center;
            justify-content: center;
            background: rgba(15, 138, 95, .1);
            color: var(--sb-green);
            font-size: 17px;
        }

        .sb-trust-card strong {
            display: block;
            color: var(--sb-ink);
            font-size: 14px;
        }

        .sb-trust-card span {
            color: var(--sb-muted);
            font-size: 12px;
        }

        .sb-checkout-shell .feature_header {
            display: none;
        }

        .sb-checkout-shell .cart_information,
        .sb-checkout-shell .__card,
        .cart-inline-checkout .checkout-step {
            border: 1px solid var(--sb-border) !important;
            border-radius: 22px !important;
            box-shadow: var(--sb-shadow);
            overflow: hidden;
        }

        .sb-checkout-shell .card-header {
            background: linear-gradient(90deg, #f3fbf7, #fff) !important;
            border-bottom: 1px solid var(--sb-border) !important;
            padding: 16px 18px;
        }

        .sb-checkout-shell .card-header b {
            color: var(--sb-ink);
            font-size: 15px;
        }

        .sb-checkout-shell .__cart-table thead th {
            background: #f7faf8;
            color: #344054;
            border: 0;
            font-size: 12px;
            white-space: nowrap;
        }

        .sb-checkout-shell .__cart-table tbody td {
            vertical-align: middle;
            border-top: 1px solid #eef2f0;
        }

        .sb-checkout-shell .__cart-input {
            border-radius: 12px;
            border: 1px solid var(--sb-border);
            min-height: 38px;
            text-align: center;
            font-weight: 700;
        }

        .sb-checkout-shell textarea,
        .cart-inline-checkout input.form-control,
        .cart-inline-checkout textarea.form-control,
        .cart-inline-checkout select.form-control {
            border-radius: 14px !important;
            border: 1px solid var(--sb-border) !important;
            min-height: 46px;
        }

        .sb-checkout-shell .btn--primary,
        .cart-inline-checkout .btn--primary {
            border: 0 !important;
            border-radius: 999px !important;
            padding: 12px 20px !important;
            font-weight: 800;
            box-shadow: 0 12px 24px rgba(15, 138, 95, .18);
        }

        .cart-inline-checkout {
            margin-top: 34px;
            scroll-margin-top: 95px;
        }

        .cart-inline-checkout {
            margin-top: 32px;
        }

        .cart-inline-checkout .container {
            max-width: 100%;
            padding-left: 0;
            padding-right: 0;
        }

        .step-indicator {
            display: flex;
            justify-content: center;
            align-items: center;
            margin-bottom: 24px;
            overflow-x: auto;
            padding-bottom: 4px;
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
            width: 34px;
            height: 34px;
            border-radius: 50%;
            background: #eef4f1;
            display: flex;
            align-items: center;
            justify-content: center;
            margin-right: 10px;
            font-weight: bold;
        }

        .step.active .step-number {
            background: {{$web_config['primary_color']}};
            color: #fff;
        }

        .step.completed .step-number {
            background: #28a745;
            color: #fff;
        }

        .step-line {
            width: 64px;
            height: 2px;
            background: var(--sb-border);
            margin: 0 15px;
        }

        .section-divider {
            border-top: 2px solid #e9ecef;
            margin: 40px 0;
            padding-top: 30px;
        }

        #payment-section {
            display: none;
        }

        .payment-locked {
            opacity: .55;
            pointer-events: none;
        }

        .checkout-step {
            background: #fff;
            padding: 22px;
            border-radius: 22px;
            margin-bottom: 20px;
        }

        .cart-inline-checkout .list-group-item {
            border-color: var(--sb-border);
            padding: 16px;
        }

        .cart-inline-checkout .card.cursor-pointer {
            border: 1px solid var(--sb-border);
            border-radius: 18px;
            transition: .2s ease;
        }

        .cart-inline-checkout .card.cursor-pointer:hover {
            transform: translateY(-2px);
            box-shadow: 0 14px 30px rgba(16, 24, 40, .08);
            border-color: rgba(15, 138, 95, .35);
        }

        @media (max-width: 767px) {
            .sb-cart-page {
                padding: 10px;
                border-radius: 18px;
            }

            .sb-cart-hero {
                padding: 22px 18px;
                border-radius: 22px;
            }

            .sb-cart-title {
                font-size: 24px;
            }

            .sb-trust-row {
                grid-template-columns: 1fr;
            }

            .step-indicator {
                justify-content: flex-start;
            }

            .step span {
                font-size: 12px;
                white-space: nowrap;
            }

            .step-line {
                width: 34px;
                margin: 0 8px;
            }

            .checkout-step {
                padding: 16px;
                border-radius: 18px;
            }

            .sb-checkout-shell .table-responsive {
                border-radius: 18px;
            }

            .sb-checkout-shell .btn-full-max-sm .btn {
                width: 100%;
                margin-bottom: 8px;
            }
        }
    </style>

@endpush

@section('content')
    <div class="container pb-5 mb-2 mt-3 rtl sb-cart-page" style="text-align: {{Session::get('direction') === "rtl" ? 'right' : 'left'}};" id="cart-summary">
        <div class="sb-cart-hero">
            <div class="sb-cart-kicker">
                <i class="fa fa-shopping-bag"></i>
                বাংলাদেশি অনলাইন শপিং চেকআউট
            </div>
            <h1 class="sb-cart-title">কার্ট, ঠিকানা ও পেমেন্ট এক জায়গায়</h1>
            <p class="sb-cart-subtitle">আপনার পণ্য যাচাই করুন, ডেলিভারি ঠিকানা দিন, তারপর নিরাপদ পেমেন্ট পদ্ধতি বেছে অর্ডার কনফার্ম করুন।</p>
        </div>

        <div class="sb-trust-row">
            <div class="sb-trust-card">
                <i class="fa fa-map-marker"></i>
                <div>
                    <strong>বাংলাদেশ ফোকাসড ডেলিভারি</strong>
                    <span>জেলা/শহর ভিত্তিক ঠিকানা</span>
                </div>
            </div>
            <div class="sb-trust-card">
                <i class="fa fa-shield"></i>
                <div>
                    <strong>নিরাপদ পেমেন্ট</strong>
                    <span>COD, Wallet ও অনলাইন গেটওয়ে</span>
                </div>
            </div>
            <div class="sb-trust-card">
                <i class="fa fa-mobile"></i>
                <div>
                    <strong>মোবাইল ফ্রেন্ডলি</strong>
                    <span>সহজ এক-পেজ অর্ডার ফ্লো</span>
                </div>
            </div>
        </div>

        <div class="sb-checkout-shell">
            @include(VIEW_FILE_NAMES['products_cart_details_partials'])
        </div>

        @isset($physical_product_view)
            <div class="cart-inline-checkout">
                @include('web-views.partials.cart-checkout-steps')
            </div>
        @endisset
    </div>
@endsection

@push('script')
    <script>
        cartQuantityInitialize();
    </script>
@endpush
