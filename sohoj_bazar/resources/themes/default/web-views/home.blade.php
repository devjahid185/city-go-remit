@extends('layouts.front-end.app')

@section('title', $web_config['name']->value.' '.translate('online_Shopping').' | '.$web_config['name']->value.' '.translate('ecommerce'))

@push('css_or_js')
    <meta property="og:image" content="{{asset('storage/app/public/company')}}/{{$web_config['web_logo']->value}}"/>
    <meta property="og:title" content="Welcome To {{$web_config['name']->value}} Home"/>
    <meta property="og:url" content="{{env('APP_URL')}}">
    <meta property="og:description" content="{{ substr(strip_tags(str_replace('&nbsp;', ' ', $web_config['about']->value)),0,160) }}">

    <meta property="twitter:card" content="{{asset('storage/app/public/company')}}/{{$web_config['web_logo']->value}}"/>
    <meta property="twitter:title" content="Welcome To {{$web_config['name']->value}} Home"/>
    <meta property="twitter:url" content="{{env('APP_URL')}}">
    <meta property="twitter:description" content="{{ substr(strip_tags(str_replace('&nbsp;', ' ', $web_config['about']->value)),0,160) }}">

    <link rel="stylesheet" href="{{asset('public/assets/front-end')}}/css/home.css"/>
    
    <link href="https://fonts.googleapis.com/css2?family=Plus+Jakarta+Sans:wght@400;500;600;700;800&display=swap" rel="stylesheet">

    <style>
        /* ==========================================
           MODERN OVERHAUL - SOHOJ BAZAR
           ========================================== */
        :root {
            --primary: {{$web_config['primary_color']}};
            --secondary: {{$web_config['secondary_color']}};
            --bg-body: #f3f5f9;
            --surface: #ffffff;
            --radius-xl: 20px;
            --radius-lg: 16px;
            --radius-md: 12px;
            --shadow-soft: 0 4px 20px rgba(0, 0, 0, 0.04);
            --shadow-hover: 0 10px 30px rgba(0, 0, 0, 0.08);
            --transition: all 0.3s cubic-bezier(0.25, 0.8, 0.25, 1);
        }

        body {
            font-family: 'Plus Jakarta Sans', sans-serif;
            background-color: var(--bg-body);
            color: #333;
        }

        /* Modernized Global Headings */
        .section-header {
            display: flex;
            align-items: center;
            justify-content: space-between;
            margin-bottom: 24px;
        }
        .section-header-title {
            font-size: 26px;
            font-weight: 800;
            color: #1a1a1a;
            letter-spacing: -0.5px;
            display: flex;
            align-items: center;
            gap: 12px;
        }
        .view-all-text {
            color: var(--primary) !important;
            font-weight: 700;
            font-size: 14px;
            text-transform: uppercase;
            letter-spacing: 0.5px;
            padding: 8px 16px;
            background: var(--surface);
            border-radius: 50px;
            box-shadow: var(--shadow-soft);
            transition: var(--transition);
            display: inline-flex;
            align-items: center;
        }
        .view-all-text:hover {
            background: var(--primary);
            color: #fff !important;
            transform: translateY(-2px);
        }

        /* Completely Redesigned Flash Deals Area */
        .flash-deal-container {
            background: linear-gradient(135deg, var(--primary) 0%, #1a1a1a 100%);
            border-radius: var(--radius-xl);
            padding: 40px;
            margin-bottom: 40px;
            position: relative;
            overflow: hidden;
            display: flex;
            align-items: center;
        }
        .flash-deal-info {
            color: #fff;
            padding-{{Session::get('direction') === "rtl" ? 'left' : 'right'}}: 40px;
        }
        .flash-deal-info h2 { color: #fff; font-weight: 800; font-size: 32px; margin-bottom: 20px;}
        .modern-countdown {
            display: flex;
            gap: 10px;
            margin-bottom: 20px;
        }
        .modern-countdown .cd-box {
            background: rgba(255,255,255,0.15);
            backdrop-filter: blur(10px);
            border: 1px solid rgba(255,255,255,0.2);
            border-radius: var(--radius-md);
            padding: 15px 12px;
            min-width: 65px;
            text-align: center;
        }
        .modern-countdown .cd-val { display: block; font-size: 22px; font-weight: 800; line-height: 1; margin-bottom: 5px; color:#fff;}
        .modern-countdown .cd-lbl { font-size: 10px; font-weight: 600; text-transform: uppercase; letter-spacing: 1px; color: rgba(255,255,255,0.8);}

        /* Deal of the Day - Overlapping Card */
        .dotd-wrapper {
            background: var(--surface);
            border-radius: var(--radius-xl);
            padding: 30px;
            box-shadow: var(--shadow-soft);
            height: 100%;
            position: relative;
            z-index: 1;
        }
        .dotd-wrapper::before {
            content: '';
            position: absolute;
            top: 0; left: 0; right: 0;
            height: 120px;
            background: var(--primary);
            border-radius: var(--radius-xl) var(--radius-xl) 0 0;
            z-index: -1;
        }
        .dotd-header { color: #fff; text-align: center; margin-bottom: 20px; font-weight: 800; }
        .dotd-img-box {
            background: #fff;
            border-radius: var(--radius-lg);
            padding: 20px;
            box-shadow: 0 10px 30px rgba(0,0,0,0.1);
            margin-bottom: 20px;
            display: flex;
            justify-content: center;
        }

        /* Rectangular Modern Categories */
        .__modern-cate-item {
            display: flex;
            align-items: center;
            background: var(--surface);
            border-radius: var(--radius-md);
            padding: 12px 16px;
            gap: 15px;
            text-decoration: none;
            color: #1a1a1a;
            box-shadow: var(--shadow-soft);
            transition: var(--transition);
            border: 1px solid rgba(0,0,0,0.02);
            height: 100%;
        }
        .__modern-cate-item:hover {
            transform: translateY(-4px);
            box-shadow: var(--shadow-hover);
            border-color: var(--primary);
        }
        .__modern-cate-item img {
            width: 45px; height: 45px; object-fit: contain;
            background: var(--bg-body); padding: 8px; border-radius: 8px;
        }
        .__modern-cate-item p { font-weight: 700; font-size: 14px; margin: 0; line-height: 1.3;}

        /* Modern List Items (Best Selling / Top Rated) */
        .modern-list-card {
            background: var(--surface);
            border-radius: var(--radius-md);
            padding: 15px;
            display: flex;
            align-items: center;
            gap: 15px;
            box-shadow: var(--shadow-soft);
            transition: var(--transition);
            border: 1px solid transparent;
            margin-bottom: 15px;
            text-decoration: none !important;
            position: relative;
            overflow: hidden;
        }
        .modern-list-card:hover {
            border-color: var(--primary);
            box-shadow: var(--shadow-hover);
            transform: scale(1.01);
        }
        .modern-list-card .img-wrap {
            width: 80px; height: 80px;
            background: var(--bg-body);
            border-radius: var(--radius-sm);
            padding: 10px;
            flex-shrink: 0;
        }
        .modern-list-card .img-wrap img { width: 100%; height: 100%; object-fit: contain; }
        .modern-list-card .info-wrap { flex-grow: 1; display: flex; flex-direction: column; justify-content: center; }
        .modern-list-card .title { font-weight: 700; color: #1a1a1a; font-size: 15px; margin-bottom: 6px; line-height: 1.4; }
        .discount-badge-modern {
            position: absolute;
            top: 10px; {{Session::get('direction') === "rtl" ? 'left: 10px;' : 'right: 10px;'}}
            background: #ff4747; color: #fff; font-size: 11px; font-weight: 800;
            padding: 4px 8px; border-radius: 4px;
        }

        /* Banner Revamp */
        .modern-banner-wrap {
            border-radius: var(--radius-xl);
            overflow: hidden;
            box-shadow: var(--shadow-soft);
            display: block;
            transition: var(--transition);
        }
        .modern-banner-wrap img { width: 100%; display: block; transition: transform 0.5s ease; }
        .modern-banner-wrap:hover { box-shadow: var(--shadow-hover); }
        .modern-banner-wrap:hover img { transform: scale(1.03); }

        /* Sleek Shipping Horizontal Cards */
        .sleek-shipping-card {
            background: var(--surface);
            border-radius: 50px;
            padding: 15px 25px;
            display: flex;
            align-items: center;
            gap: 15px;
            box-shadow: var(--shadow-soft);
            transition: var(--transition);
        }
        .sleek-shipping-card:hover { transform: translateY(-3px); box-shadow: var(--shadow-hover); background: var(--primary); }
        .sleek-shipping-card img { width: 35px; filter: grayscale(100%) opacity(0.7); transition: var(--transition); }
        .sleek-shipping-card:hover img { filter: brightness(0) invert(1); }
        .sleek-shipping-card p { margin: 0; font-weight: 700; font-size: 14px; color: #444; transition: var(--transition); }
        .sleek-shipping-card:hover p { color: #fff; }

        /* General UI Fixes */
        .card-bg { background: var(--surface); border-radius: var(--radius-xl); box-shadow: var(--shadow-soft); padding: 30px; }
        .text-accent { color: var(--primary); }

        /* Responsive Fixes */
        @media (max-width: 991px) {
            .flash-deal-container { flex-direction: column; padding: 25px; }
            .flash-deal-info { padding: 0; text-align: center; margin-bottom: 30px; }
            .modern-countdown { justify-content: center; }
            .section-header { flex-direction: column; gap: 15px; text-align: center; }
        }
    </style>

    <link rel="stylesheet" href="{{asset('public/assets/front-end')}}/css/owl.carousel.min.css"/>
    <link rel="stylesheet" href="{{asset('public/assets/front-end')}}/css/owl.theme.default.min.css"/>
@endpush

@section('content')
    @php($categories = \App\Model\Category::with('childes.childes')->where(['position' => 0])->priority()->take(11)->get())
    @php($brands = \App\Model\Brand::active()->take(15)->get())
    
    <div class="__inline-61 pt-4">
        @php($decimal_point_settings = !empty(\App\CPU\Helpers::get_business_settings('decimal_point_settings')) ? \App\CPU\Helpers::get_business_settings('decimal_point_settings') : 0)
        
        <section class="container mb-5">
            <div class="modern-banner-wrap" style="border-radius: var(--radius-xl);">
                @include('web-views.partials._home-top-slider',['main_banner'=>$main_banner])
            </div>
        </section>

        {{-- NEW FLASH DEAL LAYOUT --}}
        @if ($web_config['flash_deals'])
            <section class="container mb-5">
                <div class="flash-deal-container">
                    <div class="row align-items-center w-100 m-0">
                        <div class="col-lg-4 flash-deal-info">
                            <h2>{{ translate('Flash')}}<br><span style="color:var(--secondary)">{{ translate('Deals')}}</span></h2>
                            <div class="modern-countdown" data-countdown="{{$web_config['flash_deals']?date('m/d/Y',strtotime($web_config['flash_deals']['end_date'])):''}} 11:59:00 PM">
                                <div class="cd-box"><span class="cd-val cz-countdown-days"></span><span class="cd-lbl">{{ translate('day')}}</span></div>
                                <div class="cd-box"><span class="cd-val cz-countdown-hours"></span><span class="cd-lbl">{{ translate('hrs')}}</span></div>
                                <div class="cd-box"><span class="cd-val cz-countdown-minutes"></span><span class="cd-lbl">{{ translate('min')}}</span></div>
                                <div class="cd-box"><span class="cd-val cz-countdown-seconds"></span><span class="cd-lbl">{{ translate('sec')}}</span></div>
                            </div>
                            @if (count($web_config['flash_deals']->products)>0)
                                <a class="view-all-text mt-3" style="background:#fff; color:#000 !important;" href="{{route('flash-deals',[$web_config['flash_deals']?$web_config['flash_deals']['id']:0])}}">
                                    {{ translate('view_all')}} <i class="czi-arrow-{{Session::get('direction') === "rtl" ? 'left mr-2' : 'right ml-2'}}"></i>
                                </a>
                            @endif
                        </div>
                        <div class="col-lg-8">
                            <div class="carousel-wrap">
                                <div class="owl-carousel owl-theme" id="flash-deal-slider">
                                    @foreach($web_config['flash_deals']->products as $key=>$deal)
                                        @if( $deal->product)
                                            <div class="h-100" style="background:#fff; border-radius: var(--radius-lg); padding: 15px;">
                                                @include('web-views.partials._product-card-1',['product'=>$deal->product,'decimal_point_settings'=>$decimal_point_settings])
                                            </div>
                                        @endif
                                    @endforeach
                                </div>
                            </div>
                        </div>
                    </div>
                </div>
            </section>
        @endif

        {{-- NEW CATEGORY LAYOUT --}}
        <section class="container mb-5">
            <div class="section-header">
                <div class="section-header-title">{{ translate('Shop_by_Categories')}}</div>
                <a class="view-all-text" href="{{route('categories')}}">{{ translate('view_all')}}</a>
            </div>
            <div class="row g-3">
                @php($business_mode=\App\CPU\Helpers::get_business_settings('business_mode'))
                @php($cat_limit = $business_mode == 'multi' ? 12 : 12)
                @foreach($categories as $key=>$category)
                    @if ($key < $cat_limit)
                        <div class="col-xl-2 col-lg-3 col-md-4 col-6 mb-3">
                            <a href="{{route('products',['id'=> $category['id'],'data_from'=>'category','page'=>1])}}" class="__modern-cate-item">
                                <img onerror="this.src='{{asset('public/assets/front-end/img/image-place-holder.png')}}'" src="{{asset("storage/app/public/category/$category->icon")}}" alt="{{$category->name}}">
                                <p>{{Str::limit($category->name, 12)}}</p>
                            </a>
                        </div>
                    @endif
                @endforeach
            </div>
        </section>

        {{-- NEW DEAL OF THE DAY & LATEST LAYOUT --}}
        <div class="container mb-5">
            <div class="row g-4">
                {{-- Left: Deal of the Day Floating Card --}}
                <div class="col-xl-3 col-lg-4 mb-4 mb-lg-0">
                    <div class="dotd-wrapper">
                        @if(isset($deal_of_the_day) && isset($deal_of_the_day->product))
                            <div class="dotd-header">{{ translate('deal_of_the_day') }}</div>
                            <div class="dotd-img-box">
                                <img style="height: 180px; object-fit: contain;"
                                     src="{{\App\CPU\ProductManager::product_image_path('thumbnail')}}/{{$deal_of_the_day->product['thumbnail']}}"
                                     onerror="this.src='{{asset('public/assets/front-end/img/image-place-holder.png')}}'" alt="">
                            </div>
                            <div class="text-center">
                                @php($overallRating = \App\CPU\ProductManager::get_overall_rating($deal_of_the_day->product['reviews']))
                                <h6 class="font-weight-bold text-dark mb-2" style="font-size:16px;">{{\Illuminate\Support\Str::limit($deal_of_the_day->product['name'],40)}}</h6>
                                <div class="rating-show mb-3 d-flex justify-content-center align-items-center gap-2">
                                    <span class="d-inline-block font-size-sm">
                                        @for($inc=0;$inc<5;$inc++)
                                            @if($inc<$overallRating[0])
                                                <i class="sr-star czi-star-filled active" style="color: #ffb500;"></i>
                                            @else
                                                <i class="sr-star czi-star" style="color: #e2e8f0;"></i>
                                            @endif
                                        @endfor
                                    </span>
                                    <span class="text-muted" style="font-size: 12px; font-weight:700;">({{$deal_of_the_day->product->reviews_count}})</span>
                                </div>
                                <div class="mb-4">
                                    @if($deal_of_the_day->product->discount > 0)
                                        <strike class="text-muted mr-2" style="font-weight:600;">{{\App\CPU\Helpers::currency_converter($deal_of_the_day->product->unit_price)}}</strike>
                                    @endif
                                    <span class="text-accent font-weight-bold" style="font-size: 22px;">
                                        {{\App\CPU\Helpers::currency_converter(
                                            $deal_of_the_day->product->unit_price-(\App\CPU\Helpers::get_product_discount($deal_of_the_day->product,$deal_of_the_day->product->unit_price))
                                        )}}
                                    </span>
                                </div>
                                <button class="btn btn-block py-3" style="background: var(--primary); color:#fff; font-weight:800; border-radius:50px; box-shadow:0 8px 20px rgba(0,0,0,0.15);"
                                        onclick="location.href='{{route('product',$deal_of_the_day->product->slug)}}'">{{translate('buy_now')}}
                                </button>
                            </div>
                        @else
                            @php($product=\App\Model\Product::active()->inRandomOrder()->first())
                            @if(isset($product))
                                <div class="dotd-header">{{ translate('recommended_product') }}</div>
                                <div class="dotd-img-box">
                                    <img style="height: 180px; object-fit: contain;"
                                         src="{{\App\CPU\ProductManager::product_image_path('thumbnail')}}/{{$product['thumbnail']}}"
                                         onerror="this.src='{{asset('public/assets/front-end/img/image-place-holder.png')}}'" alt="">
                                </div>
                                <div class="text-center">
                                    @php($overallRating = \App\CPU\ProductManager::get_overall_rating($product['reviews']))
                                    <h6 class="font-weight-bold text-dark mb-2" style="font-size:16px;">{{\Illuminate\Support\Str::limit($product['name'],40)}}</h6>
                                    <div class="rating-show mb-3 d-flex justify-content-center align-items-center gap-2">
                                        <span class="d-inline-block font-size-sm">
                                            @for($inc=0;$inc<5;$inc++)
                                                @if($inc<$overallRating[0])
                                                    <i class="sr-star czi-star-filled active" style="color: #ffb500;"></i>
                                                @else
                                                    <i class="sr-star czi-star" style="color: #e2e8f0;"></i>
                                                @endif
                                            @endfor
                                        </span>
                                        <span class="text-muted" style="font-size: 12px; font-weight:700;">({{$product->reviews_count}})</span>
                                    </div>
                                    <div class="mb-4">
                                        @if($product->discount > 0)
                                            <strike class="text-muted mr-2" style="font-weight:600;">{{\App\CPU\Helpers::currency_converter($product->unit_price)}}</strike>
                                        @endif
                                        <span class="text-accent font-weight-bold" style="font-size: 22px;">
                                            {{\App\CPU\Helpers::currency_converter(
                                                $product->unit_price-(\App\CPU\Helpers::get_product_discount($product,$product->unit_price))
                                            )}}
                                        </span>
                                    </div>
                                    <button class="btn btn-block py-3" style="background: var(--primary); color:#fff; font-weight:800; border-radius:50px; box-shadow:0 8px 20px rgba(0,0,0,0.15);"
                                            onclick="location.href='{{route('product',$product->slug)}}'">{{translate('buy_now')}}
                                    </button>
                                </div>
                            @endif
                        @endif
                    </div>
                </div>
                
                {{-- Right: Latest Products Grid --}}
                <div class="col-xl-9 col-lg-8">
                    <div class="card-bg">
                        <div class="section-header">
                            <div class="section-header-title">{{ translate('latest_products')}}</div>
                            <a class="view-all-text" href="{{route('products',['data_from'=>'latest'])}}">{{ translate('view_all')}}</a>
                        </div>
                        <div class="row g-3">
                            @php($latest_products = $latest_products->take(8))
                            @foreach($latest_products as $product)
                                <div class="col-xl-3 col-md-4 col-sm-6 col-6 mb-4">
                                    <div class="h-100 bg-white" style="border-radius: var(--radius-md); box-shadow: var(--shadow-soft);">
                                        @include('web-views.partials._single-product',['product'=>$product,'decimal_point_settings'=>$decimal_point_settings])
                                    </div>
                                </div>
                            @endforeach
                        </div>
                    </div>
                </div>
            </div>
        </div>

        {{-- NEW BRANDS ROW --}}
        @if($web_config['brand_setting'])
            <section class="container mb-5">
                <div class="card-bg">
                    <div class="section-header">
                        <div class="section-header-title">{{translate('popular_brands')}}</div>
                        <a class="view-all-text" href="{{route('brands')}}">{{ translate('view_all')}}</a>
                    </div>
                    <div class="brand-slider">
                        <div class="owl-carousel owl-theme" id="brands-slider">
                            @foreach($brands as $brand)
                                <div class="text-center p-2">
                                    <a href="{{route('products',['id'=> $brand['id'],'data_from'=>'brand','page'=>1])}}" class="d-block" style="background: var(--bg-body); border-radius: 50%; padding:20px; transition: var(--transition);">
                                        <img onerror="this.src='{{asset('public/assets/front-end/img/image-place-holder.png')}}'"
                                             src="{{asset("storage/app/public/brand/$brand->image")}}"
                                             alt="{{$brand->name}}" style="height: 60px; width:100%; object-fit:contain;">
                                    </a>
                                </div>
                            @endforeach
                        </div>
                    </div>
                </div>
            </section>
        @endif

        {{-- NEW FEATURED PRODUCTS --}}
        @if ($featured_products->count() > 0 )
            <div class="container mb-5">
                <div class="section-header">
                    <div class="section-header-title">{{ translate('featured_products')}}</div>
                </div>
                <div class="carousel-wrap">
                    <div class="owl-carousel owl-theme" id="featured_products_list">
                        @foreach($featured_products as $product)
                            <div class="h-100 bg-white p-2" style="border-radius: var(--radius-md); box-shadow: var(--shadow-soft);">
                                @include('web-views.partials._feature-product',['product'=>$product, 'decimal_point_settings'=>$decimal_point_settings])
                            </div>
                        @endforeach
                    </div>
                </div>
            </div>
        @endif

        {{-- NEW BEST SELLING & TOP RATED LISTS --}}
        <div class="container mb-5">
            <div class="row g-4">
                <div class="col-lg-6">
                    <div class="card-bg h-100">
                        <div class="section-header">
                            <div class="section-header-title">
                                <span style="background: #ffecb3; padding: 10px; border-radius: 12px; display:inline-flex;">🔥</span>
                                {{ translate('best_sellings')}}
                            </div>
                            <a class="view-all-text" href="{{route('products',['data_from'=>'best-selling','page'=>1])}}">{{ translate('view_all')}}</a>
                        </div>
                        <div>
                            @foreach($bestSellProduct as $key=>$bestSell)
                                @if($bestSell->product && $key<4)
                                    <a class="modern-list-card" href="{{route('product',$bestSell->product->slug)}}">
                                        @if($bestSell->product->discount > 0)
                                            <div class="discount-badge-modern">
                                                @if ($bestSell->product->discount_type == 'percent')
                                                    -{{round($bestSell->product->discount)}}%
                                                @elseif($bestSell->product->discount_type =='flat')
                                                    -{{\App\CPU\Helpers::currency_converter($bestSell->product->discount)}}
                                                @endif
                                            </div>
                                        @endif
                                        <div class="img-wrap">
                                            <img onerror="this.src='{{asset('public/assets/front-end/img/image-place-holder.png')}}'" src="{{\App\CPU\ProductManager::product_image_path('thumbnail')}}/{{$bestSell->product['thumbnail']}}" alt="Product"/>
                                        </div>
                                        <div class="info-wrap">
                                            <div class="title">{{\Illuminate\Support\Str::limit($bestSell->product['name'],60)}}</div>
                                            @php($bestSell_overallRating = \App\CPU\ProductManager::get_overall_rating($bestSell->product['reviews']))
                                            <div class="d-flex align-items-center mb-2">
                                                <i class="czi-star-filled active" style="color: #ffb500; font-size:12px;"></i>
                                                <span class="ml-1 font-weight-bold" style="font-size:13px; color:#555;">{{$bestSell_overallRating[0]}} ({{$bestSell->product->reviews_count}})</span>
                                            </div>
                                            <div class="d-flex align-items-center gap-2">
                                                <span class="text-accent font-weight-bold" style="font-size: 18px;">
                                                    {{\App\CPU\Helpers::currency_converter(
                                                        $bestSell->product->unit_price-(\App\CPU\Helpers::get_product_discount($bestSell->product,$bestSell->product->unit_price))
                                                    )}}
                                                </span>
                                                @if($bestSell->product->discount > 0)
                                                    <strike class="text-muted" style="font-size: 13px; font-weight:600;">{{\App\CPU\Helpers::currency_converter($bestSell->product->unit_price)}}</strike>
                                                @endif
                                            </div>
                                        </div>
                                    </a>
                                @endif
                            @endforeach
                        </div>
                    </div>
                </div>

                <div class="col-lg-6">
                    <div class="card-bg h-100">
                        <div class="section-header">
                            <div class="section-header-title">
                                <span style="background: #d4edda; padding: 10px; border-radius: 12px; display:inline-flex;">⭐</span>
                                {{ translate('top_rated')}}
                            </div>
                            <a class="view-all-text" href="{{route('products',['data_from'=>'top-rated','page'=>1])}}">{{ translate('view_all')}}</a>
                        </div>
                        <div>
                            @foreach($topRated as $key=>$top)
                                @if($top->product && $key<4)
                                    <a class="modern-list-card" href="{{route('product',$top->product->slug)}}">
                                        @if($top->product->discount > 0)
                                            <div class="discount-badge-modern">
                                                @if ($top->product->discount_type == 'percent')
                                                    -{{round($top->product->discount)}}%
                                                @elseif($top->product->discount_type =='flat')
                                                    -{{\App\CPU\Helpers::currency_converter($top->product->discount)}}
                                                @endif
                                            </div>
                                        @endif
                                        <div class="img-wrap">
                                            <img onerror="this.src='{{asset('public/assets/front-end/img/image-place-holder.png')}}'" src="{{\App\CPU\ProductManager::product_image_path('thumbnail')}}/{{$top->product['thumbnail']}}" alt="Product"/>
                                        </div>
                                        <div class="info-wrap">
                                            <div class="title">{{\Illuminate\Support\Str::limit($top->product['name'],60)}}</div>
                                            @php($top_overallRating = \App\CPU\ProductManager::get_overall_rating($top->product['reviews']))
                                            <div class="d-flex align-items-center mb-2">
                                                <i class="czi-star-filled active" style="color: #ffb500; font-size:12px;"></i>
                                                <span class="ml-1 font-weight-bold" style="font-size:13px; color:#555;">{{$top_overallRating[0]}} ({{$top->product->reviews_count}})</span>
                                            </div>
                                            <div class="d-flex align-items-center gap-2">
                                                <span class="text-accent font-weight-bold" style="font-size: 18px;">
                                                    {{\App\CPU\Helpers::currency_converter(
                                                        $top->product->unit_price-(\App\CPU\Helpers::get_product_discount($top->product,$top->product->unit_price))
                                                    )}}
                                                </span>
                                                @if($top->product->discount > 0)
                                                    <strike class="text-muted" style="font-size: 13px; font-weight:600;">{{\App\CPU\Helpers::currency_converter($top->product->unit_price)}}</strike>
                                                @endif
                                            </div>
                                        </div>
                                    </a>
                                @endif
                            @endforeach
                        </div>
                    </div>
                </div>
            </div>
        </div>

        {{-- NEW BANNERS ROW --}}
        <div class="container mb-5">
            <div class="row g-4">
                @foreach(\App\Model\Banner::where('banner_type','Footer Banner')->where('published',1)->orderBy('id','desc')->take(2)->get() as $banner)
                    <div class="col-md-6">
                        <a href="{{$banner->url}}" class="modern-banner-wrap">
                            <img onerror="this.src='{{asset('public/assets/front-end/img/image-place-holder.png')}}'" src="{{asset('storage/app/public/banner')}}/{{$banner['photo']}}">
                        </a>
                    </div>
                @endforeach
            </div>
        </div>

        {{-- NEW SELLERS GRID --}}
        @if ($business_mode == 'multi')
            @if(count($top_sellers) > 0)
                <div class="container mb-5">
                    <div class="card-bg">
                        <div class="section-header">
                            <div class="section-header-title">{{ translate('top_sellers')}}</div>
                            <a class="view-all-text" href="{{route('sellers')}}">{{ translate('view_all')}}</a>
                        </div>
                        <div class="row g-4 justify-content-center">
                            @foreach($top_sellers as $key=>$seller)
                                @if ($key<6 && $seller->shop)
                                    <div class="col-lg-2 col-md-3 col-4">
                                        <a href="{{route('shopView',['id'=>$seller['id']])}}" class="d-flex flex-column align-items-center text-decoration-none group">
                                            <div class="position-relative overflow-hidden mb-3" style="width: 100px; height:100px; border-radius: 50%; box-shadow: var(--shadow-soft); transition: var(--transition);">
                                                @php($shop=$seller->shop)
                                                @php($current_date = date('Y-m-d'))
                                                @php($start_date = date('Y-m-d', strtotime($shop['vacation_start_date'])))
                                                @php($end_date = date('Y-m-d', strtotime($shop['vacation_end_date'])))
                                                @if($shop->vacation_status && ($current_date >= $start_date) && ($current_date <= $end_date) || $shop->temporary_close)
                                                    <div class="position-absolute w-100 h-100 d-flex align-items-center justify-content-center" style="background: rgba(0,0,0,0.5); z-index:2;">
                                                        <span class="badge badge-danger">{{translate('closed')}}</span>
                                                    </div>
                                                @endif
                                                <img onerror="this.src='{{asset('public/assets/front-end/img/image-place-holder.png')}}'"
                                                     src="{{asset("storage/app/public/shop")}}/{{$seller->shop->image}}" class="w-100 h-100" style="object-fit: cover;">
                                            </div>
                                            <span class="font-weight-bold text-dark text-center px-2" style="font-size: 15px; line-height: 1.2;">{{Str::limit($seller->shop->name, 20)}}</span>
                                        </a>
                                    </div>
                                @endif
                            @endforeach
                        </div>
                    </div>
                </div>
            @endif
        @endif

        {{-- NEW ARRIVALS --}}
        <div class="container mb-5">
            <div class="section-header">
                <div class="section-header-title">{{ translate('new_arrivals')}}</div>
            </div>
            <div class="carousel-wrap">
                <div class="owl-carousel owl-theme" id="new-arrivals-product">
                    @foreach($latest_products as $key=>$product)
                        <div class="h-100 bg-white p-2" style="border-radius: var(--radius-md); box-shadow: var(--shadow-soft);">
                            @include('web-views.partials._product-card-1',['product'=>$product,'decimal_point_settings'=>$decimal_point_settings])
                        </div>
                    @endforeach
                </div>
            </div>
        </div>

        {{-- CATEGORIZED PRODUCTS WIDE --}}
        @foreach($home_categories as $category)
            <section class="container mb-5">
                <div class="card-bg p-0 overflow-hidden">
                    <div class="p-4 border-bottom d-flex justify-content-between align-items-center bg-light">
                        <div class="section-header-title text-uppercase m-0">{{Str::limit($category['name'],25)}}</div>
                        <a class="view-all-text" style="background: transparent; box-shadow:none; border: 2px solid var(--primary);" href="{{route('products',['id'=> $category['id'],'data_from'=>'category','page'=>1])}}">{{ translate('view_all')}}</a>
                    </div>
                    <div class="p-4">
                        <div class="row g-3">
                            <div class="col-lg-3 d-none d-lg-flex align-items-center justify-content-center bg-light rounded" style="min-height: 300px;">
                                <a href="{{route('products',['id'=> $category['id'],'data_from'=>'category','page'=>1])}}" class="text-center transition-all hover-scale">
                                    <img style="max-height: 150px; object-fit:contain; filter: drop-shadow(0 10px 10px rgba(0,0,0,0.1));" onerror="this.src='{{asset('public/assets/front-end/img/image-place-holder.png')}}'" src="{{asset('storage/app/public/category')}}/{{$category['icon']}}">
                                    <h4 class="mt-4 font-weight-bold text-dark">{{$category['name']}}</h4>
                                </a>
                            </div>
                            <div class="col-lg-9">
                                <div class="row g-3">
                                    @foreach($category['products'] as $key=>$product)
                                        @if ($key<4)
                                            <div class="col-md-3 col-sm-4 col-6">
                                                <div class="bg-white border rounded h-100 hover-shadow transition-all">
                                                    @include('web-views.partials._category-single-product',['product'=>$product,'decimal_point_settings'=>$decimal_point_settings])
                                                </div>
                                            </div>
                                        @endif
                                    @endforeach
                                </div>
                            </div>
                        </div>
                    </div>
                </div>
            </section>
        @endforeach

        {{-- NEW SLEEK POLICIES / SHIPPING --}}
        <div class="container pb-5">
            <div class="row g-3">
                <div class="col-lg-3 col-md-6">
                    <div class="sleek-shipping-card">
                        <img src="{{asset("public/assets/front-end/png/delivery.png")}}" alt="">
                        <p>{{ translate('fast_delivery_across_country')}}</p>
                    </div>
                </div>
                <div class="col-lg-3 col-md-6">
                    <div class="sleek-shipping-card">
                        <img src="{{asset("public/assets/front-end/png/Payment.png")}}" alt="">
                        <p>{{ translate('safe_payment')}}</p>
                    </div>
                </div>
                <div class="col-lg-3 col-md-6">
                    <div class="sleek-shipping-card">
                        <img src="{{asset("public/assets/front-end/png/money.png")}}" alt="">
                        <p>{{ translate('7_Days_Return_Policy')}}</p>
                    </div>
                </div>
                <div class="col-lg-3 col-md-6">
                    <div class="sleek-shipping-card">
                        <img src="{{asset("public/assets/front-end/png/Genuine.png")}}" alt="">
                        <p>100% {{ translate('Authentic_Products')}}</p>
                    </div>
                </div>
            </div>
        </div>
    </div>
@endsection

@push('script')
    <script src="{{asset('public/assets/front-end')}}/js/owl.carousel.min.js"></script>

    <script>
        // Modified JS for Countdown format to fit new UI
        $(document).ready(function() {
            $('[data-countdown]').each(function() {
                var $this = $(this), finalDate = $(this).data('countdown');
                $this.countdown(finalDate, function(event) {
                    $this.find('.cz-countdown-days').html(event.strftime('%D'));
                    $this.find('.cz-countdown-hours').html(event.strftime('%H'));
                    $this.find('.cz-countdown-minutes').html(event.strftime('%M'));
                    $this.find('.cz-countdown-seconds').html(event.strftime('%S'));
                });
            });
        });

        $('#flash-deal-slider').owlCarousel({
            loop: false, autoplay: false, margin: 20, nav: true,
            navText: ["<i class='czi-arrow-left'></i>", "<i class='czi-arrow-right'></i>"],
            dots: false, autoplayHoverPause: true,
            '{{session('direction')}}': false,
            responsive: { 0: { items: 1 }, 540: { items: 2 }, 992: { items: 2 }, 1200: { items: 2 }, 1400: { items: 3 } }
        });

        $('#web-feature-deal-slider').owlCarousel({
            loop: false, autoplay: true, margin: 20, nav: false, dots: false, autoplayHoverPause: true,
            '{{session('direction')}}': true,
            responsive: { 0: { items: 1 }, 540: { items: 2 }, 992: { items: 2 } }
        });

        $('#new-arrivals-product').owlCarousel({
            loop: true, autoplay: false, margin: 20, nav: true,
            navText: ["<i class='czi-arrow-{{Session::get('direction') === "rtl" ? 'right' : 'left'}}'></i>", "<i class='czi-arrow-{{Session::get('direction') === "rtl" ? 'left' : 'right'}}'></i>"],
            dots: false, autoplayHoverPause: true,
            '{{session('direction')}}': true,
            responsive: { 0: { items: 1 }, 540: { items: 2 }, 992: { items: 3 }, 1200: { items: 4 }, 1400: { items: 5 } }
        });

        $('#featured_products_list').owlCarousel({
            loop: true, autoplay: false, margin: 20, nav: true,
            navText: ["<i class='czi-arrow-left'></i>", "<i class='czi-arrow-right'></i>"],
            dots: false, autoplayHoverPause: true,
            '{{session('direction')}}': false,
            responsive: { 0: { items: 1 }, 540: { items: 2 }, 768: { items: 3 }, 992: { items: 4 }, 1200: { items: 5 } }
        });

        $('#brands-slider').owlCarousel({
            loop: false, autoplay: true, margin: 15, nav: false,
            '{{session('direction')}}': true, dots: false, autoplayHoverPause: true,
            responsive: { 0: { items: 3 }, 540: { items: 5 }, 768: { items: 6 }, 992: { items: 8 }, 1200: { items: 10 } }
        });
    </script>
@endpush