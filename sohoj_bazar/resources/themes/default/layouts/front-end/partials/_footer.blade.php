<!-- Footer -->
<style>
    /* Modern Footer Variables */
    :root {
        --footer-bg: {{$web_config['primary_color']}}08;
        --footer-title-color: #2b2b2b;
        --footer-text-color: #555555;
        --radius-md: 12px;
        --transition: all 0.3s ease;
    }

    /* Modern Help Cards (About, Contact, FAQ) */
    .modern-help-card {
        background: #ffffff;
        border-radius: var(--radius-md);
        padding: 24px 15px;
        display: flex;
        flex-direction: column;
        align-items: center;
        justify-content: center;
        text-decoration: none !important;
        box-shadow: 0 4px 15px rgba(0,0,0,0.03);
        border: 1px solid rgba(0,0,0,0.02);
        transition: var(--transition);
        height: 100%;
    }
    .modern-help-card:hover {
        transform: translateY(-5px);
        box-shadow: 0 8px 25px rgba(0,0,0,0.08);
    }
    .modern-help-card img {
        width: 50px;
        height: 50px;
        object-fit: contain;
        margin-bottom: 15px;
        transition: var(--transition);
    }
    .modern-help-card:hover img {
        transform: scale(1.1);
    }
    .modern-help-card p {
        color: var(--footer-title-color);
        font-weight: 600;
        font-size: 15px;
        margin: 0;
    }

    /* Footer Typography & Layout */
    .modern-footer {
        background-color: var(--footer-bg);
        border-top: 1px solid rgba(0,0,0,0.03);
    }
    .footer-header {
        color: var(--footer-title-color);
        font-size: 16px;
        font-weight: 700;
        text-transform: uppercase;
        letter-spacing: 0.5px;
        margin-bottom: 20px;
        position: relative;
        padding-bottom: 12px;
    }
    .footer-header::after {
        content: '';
        position: absolute;
        bottom: 0;
        {{Session::get('direction') === "rtl" ? 'right: 0;' : 'left: 0;'}}
        width: 40px;
        height: 3px;
        background: {{$web_config['primary_color']}};
        border-radius: 5px;
    }

    /* Footer Links */
    .modern-footer-list {
        list-style: none;
        padding: 0;
        margin: 0;
    }
    .modern-footer-list li {
        margin-bottom: 12px;
    }
    .modern-footer-link {
        color: var(--footer-text-color);
        text-decoration: none;
        font-size: 14px;
        font-weight: 500;
        transition: var(--transition);
        display: inline-flex;
        align-items: center;
    }
    .modern-footer-link:hover {
        color: {{$web_config['primary_color']}};
        transform: translateX({{Session::get('direction') === "rtl" ? '-5px' : '5px'}});
    }

    /* App Buttons */
    .app-btn-wrap a {
        display: block;
        transition: var(--transition);
        border-radius: 8px;
        overflow: hidden;
    }
    .app-btn-wrap a:hover {
        transform: translateY(-3px);
        box-shadow: 0 4px 12px rgba(0,0,0,0.1);
    }

    /* Modern Newsletter Form */
    .modern-newsletter-form {
        display: flex;
        background: #ffffff;
        border-radius: 50px;
        padding: 5px;
        box-shadow: 0 4px 15px rgba(0,0,0,0.04);
        border: 1px solid rgba(0,0,0,0.05);
        margin-top: 15px;
    }
    .modern-newsletter-input {
        border: none;
        background: transparent;
        padding: 10px 20px;
        width: 100%;
        outline: none;
        font-size: 14px;
        color: #333;
    }
    .modern-newsletter-btn {
        background: {{$web_config['primary_color']}};
        color: #ffffff;
        border: none;
        border-radius: 50px;
        padding: 10px 25px;
        font-weight: 600;
        font-size: 14px;
        cursor: pointer;
        transition: var(--transition);
    }
    .modern-newsletter-btn:hover {
        background: {{$web_config['secondary_color']}};
        box-shadow: 0 4px 10px rgba(0,0,0,0.1);
    }

    /* Contact Info Block */
    .contact-info-item {
        display: flex;
        align-items: flex-start;
        margin-bottom: 16px;
    }
    .contact-info-icon {
        width: 32px;
        height: 32px;
        background: #ffffff;
        border-radius: 50%;
        display: flex;
        align-items: center;
        justify-content: center;
        color: {{$web_config['primary_color']}};
        font-size: 14px;
        box-shadow: 0 2px 8px rgba(0,0,0,0.05);
        margin-{{Session::get('direction') === "rtl" ? 'left' : 'right'}}: 12px;
        flex-shrink: 0;
    }
    .contact-info-text {
        color: var(--footer-text-color);
        font-size: 14px;
        font-weight: 500;
        line-height: 1.5;
        word-break: break-word;
    }

    /* Bottom Footer (Copyright & Social) */
    .bottom-footer {
        background: #ffffff;
        border-top: 1px solid rgba(0,0,0,0.05);
        padding: 20px 0;
    }
    .modern-social-btn {
        width: 36px;
        height: 36px;
        background: var(--footer-bg);
        color: var(--footer-text-color);
        border-radius: 50%;
        display: inline-flex;
        align-items: center;
        justify-content: center;
        text-decoration: none !important;
        transition: var(--transition);
        margin-{{Session::get('direction') === "rtl" ? 'left' : 'right'}}: 10px;
    }
    .modern-social-btn:hover {
        background: {{$web_config['primary_color']}};
        color: #ffffff;
        transform: translateY(-3px);
        box-shadow: 0 4px 10px rgba(0,0,0,0.1);
    }
    .modern-social-btn svg {
        transition: var(--transition);
    }
    .modern-social-btn:hover svg polygon, 
    .modern-social-btn:hover svg path, 
    .modern-social-btn:hover svg g {
        fill: #ffffff !important;
        opacity: 1 !important;
    }
</style>

<div class="__inline-9 rtl">
    
    <!-- Info Cards Section (About, Contact, FAQ) -->
    <div class="container mt-4 mb-5">
        <div class="row g-4 justify-content-center">
            <div class="col-lg-4 col-md-4 col-sm-6 mb-3 mb-md-0">
                <a href="{{route('about-us')}}" class="modern-help-card">
                    <img src="{{asset("public/assets/front-end/png/about company.png")}}" alt="About Us">
                    <p>{{ translate('about_Company')}}</p>
                </a>
            </div>
            <div class="col-lg-4 col-md-4 col-sm-6 mb-3 mb-md-0">
                <a href="{{route('contacts')}}" class="modern-help-card">
                    <img src="{{asset("public/assets/front-end/png/contact us.png")}}" alt="Contact Us">
                    <p>{{ translate('contact_Us')}}</p>
                </a>
            </div>
            <div class="col-lg-4 col-md-4 col-sm-6 mb-3 mb-md-0">
                <a href="{{route('helpTopic')}}" class="modern-help-card">
                    <img src="{{asset("public/assets/front-end/png/faq.png")}}" alt="FAQ">
                    <p>{{ translate('FAQ')}}</p>
                </a>
            </div>
        </div>
    </div>
    
    <!-- Payment Banner Section -->
    <div class="container text-center mb-5">
        <img src="{{ asset('public/assets/front-end/png/eps.png') }}" 
             alt="Payment Methods" 
             class="img-fluid"
             style="max-height: 50px; opacity: 0.9; object-fit: contain; transition: all 0.3s;"
             onmouseover="this.style.opacity='1'" onmouseout="this.style.opacity='0.9'">
    </div>

    <!-- Main Footer -->
    <footer class="modern-footer rtl">
        <div class="pt-5 pb-4">
            <div class="container">
                <div class="row {{Session::get('direction') === "rtl" ? 'text-right' : 'text-left'}}">
                    
                    <!-- Column 1: Logo & App Download -->
                    <div class="col-lg-3 col-md-6 mb-5 mb-lg-0">
                        <a class="d-block mb-4" href="{{route('home')}}">
                            <img class="img-fluid" style="max-height: 50px; object-fit:contain;" 
                                 src="{{asset("storage/app/public/company/")}}/{{ $web_config['footer_logo']->value }}"
                                 onerror="this.src='{{asset('public/assets/front-end/img/image-place-holder.png')}}'"
                                 alt="{{ $web_config['name']->value }}"/>
                        </a>

                        @if($web_config['ios']['status'] || $web_config['android']['status'])
                            <h6 class="footer-header">{{translate('download_our_app')}}</h6>
                            <div class="d-flex flex-wrap app-btn-wrap gap-2">
                                @if($web_config['ios']['status'])
                                    <div class="{{Session::get('direction') === "rtl" ? 'ml-2' : 'mr-2'}} mb-2" style="width: 130px;">
                                        <a href="{{ $web_config['ios']['link'] }}" target="_blank">
                                            <img class="w-100" src="{{asset("public/assets/front-end/png/apple_app.png")}}" alt="App Store">
                                        </a>
                                    </div>
                                @endif
                                @if($web_config['android']['status'])
                                    <div class="mb-2" style="width: 130px;">
                                        <a href="{{ $web_config['android']['link'] }}" target="_blank">
                                            <img class="w-100" src="{{asset("public/assets/front-end/png/google_app.png")}}" alt="Play Store">
                                        </a>
                                    </div>
                                @endif
                            </div>
                        @endif
                    </div>

                    <!-- Column 2: Special Links -->
                    <div class="col-lg-2 col-md-6 mb-5 mb-lg-0">
                        <h6 class="footer-header">{{translate('special')}}</h6>
                        <ul class="modern-footer-list">
                            @php($flash_deals=\App\Model\FlashDeal::where(['status'=>1,'deal_type'=>'flash_deal'])->whereDate('start_date','<=',date('Y-m-d'))->whereDate('end_date','>=',date('Y-m-d'))->first())
                            @if(isset($flash_deals))
                                <li>
                                    <a class="modern-footer-link" href="{{route('flash-deals',[$flash_deals['id']])}}">
                                        {{translate('flash_deal')}}
                                    </a>
                                </li>
                            @endif
                            <li>
                                <a class="modern-footer-link" href="{{route('products',['data_from'=>'featured','page'=>1])}}">
                                    {{translate('featured_products')}}
                                </a>
                            </li>
                            <li>
                                <a class="modern-footer-link" href="{{route('products',['data_from'=>'latest','page'=>1])}}">
                                    {{translate('latest_products')}}
                                </a>
                            </li>
                            <li>
                                <a class="modern-footer-link" href="{{route('products',['data_from'=>'best-selling','page'=>1])}}">
                                    {{translate('best_selling_product')}}
                                </a>
                            </li>
                            <li>
                                <a class="modern-footer-link" href="{{route('products',['data_from'=>'top-rated','page'=>1])}}">
                                    {{translate('top_rated_product')}}
                                </a>
                            </li>
                        </ul>
                    </div>

                    <!-- Column 3: Account & Policies -->
                    <div class="col-lg-3 col-md-6 mb-5 mb-lg-0">
                        <h6 class="footer-header">{{translate('account_&_shipping_info')}}</h6>
                        @php($refund_policy = \App\CPU\Helpers::get_business_settings('refund-policy'))
                        @php($return_policy = \App\CPU\Helpers::get_business_settings('return-policy'))
                        @php($cancellation_policy = \App\CPU\Helpers::get_business_settings('cancellation-policy'))
                        
                        <ul class="modern-footer-list">
                            <li>
                                <a class="modern-footer-link" href="{{auth('customer')->check() ? route('user-account') : route('customer.auth.login')}}">
                                    {{translate('profile_info')}}
                                </a>
                            </li>
                            @if(!auth('customer')->check())
                                <li>
                                    <a class="modern-footer-link" href="{{route('customer.auth.login')}}">
                                        {{translate('wish_list')}}
                                    </a>
                                </li>
                            @endif
                            <li>
                                <a class="modern-footer-link" href="{{route('track-order.index')}}">
                                    {{translate('track_order')}}
                                </a>
                            </li>
                            @if(isset($refund_policy['status']) && $refund_policy['status'] == 1)
                                <li>
                                    <a class="modern-footer-link" href="{{route('refund-policy')}}">
                                        {{translate('refund_policy')}}
                                    </a>
                                </li>
                            @endif
                            @if(isset($return_policy['status']) && $return_policy['status'] == 1)
                                <li>
                                    <a class="modern-footer-link" href="{{route('return-policy')}}">
                                        {{translate('return_policy')}}
                                    </a>
                                </li>
                            @endif
                            @if(isset($cancellation_policy['status']) && $cancellation_policy['status'] == 1)
                                <li>
                                    <a class="modern-footer-link" href="{{route('cancellation-policy')}}">
                                        {{translate('cancellation_policy')}}
                                    </a>
                                </li>
                            @endif
                        </ul>
                    </div>

                    <!-- Column 4: Newsletter & Contact -->
                    <div class="col-lg-4 col-md-6 mb-5 mb-lg-0">
                        <!-- Newsletter -->
                        <div class="mb-4">
                            <h6 class="footer-header">{{translate('newsletter')}}</h6>
                            <p class="text-muted" style="font-size: 14px; margin-bottom: 10px;">{{translate('subscribe_to_our_new_channel_to_get_latest_updates')}}</p>
                            <form action="{{ route('subscription') }}" method="post" class="modern-newsletter-form">
                                @csrf
                                <input type="email" name="subscription_email" class="modern-newsletter-input"
                                       placeholder="{{translate('your_Email_Address')}}" required 
                                       style="text-align: {{Session::get('direction') === "rtl" ? 'right' : 'left'}};">
                                <button class="modern-newsletter-btn" type="submit">
                                    {{translate('subscribe')}}
                                </button>
                            </form>
                        </div>

                        <!-- Contact Details -->
                        <div>
                            <h6 class="footer-header">{{ translate('start_a_conversation')}} & {{ translate('address')}}</h6>
                            
                            <div class="contact-info-item">
                                <div class="contact-info-icon"><i class="fa fa-phone"></i></div>
                                <a href="tel:{{\App\CPU\Helpers::get_business_settings('company_phone')}}" class="contact-info-text text-decoration-none">
                                    {{\App\CPU\Helpers::get_business_settings('company_phone')}}
                                </a>
                            </div>

                            <div class="contact-info-item">
                                <div class="contact-info-icon"><i class="fa fa-envelope"></i></div>
                                <a href="mailto:{{\App\CPU\Helpers::get_business_settings('company_email')}}" class="contact-info-text text-decoration-none">
                                    {{\App\CPU\Helpers::get_business_settings('company_email')}}
                                </a>
                            </div>

                            <div class="contact-info-item">
                                <div class="contact-info-icon"><i class="fa fa-user-o"></i></div>
                                <a href="{{auth('customer')->check() ? route('account-tickets') : route('customer.auth.login')}}" class="contact-info-text text-decoration-none">
                                    {{ translate('support_ticket')}}
                                </a>
                            </div>

                            <div class="contact-info-item">
                                <div class="contact-info-icon"><i class="fa fa-map-marker"></i></div>
                                <div class="contact-info-text">
                                    {{ \App\CPU\Helpers::get_business_settings('shop_address')}}
                                </div>
                            </div>
                        </div>
                    </div>
                </div>
            </div>
        </div>

        <!-- Bottom Footer (Copyright, Social & Policies) -->
        <div class="bottom-footer">
            <div class="container">
                <div class="d-flex flex-column flex-md-row justify-content-between align-items-center gap-3">
                    
                    <!-- Copyright -->
                    <div class="text-center text-md-{{Session::get('direction') === "rtl" ? 'right' : 'left'}}">
                        <p class="m-0 text-muted font-weight-bold" style="font-size: 14px;">{{ $web_config['copyright_text']->value }}</p>
                    </div>

                    <!-- Social Icons -->
                    <div class="d-flex flex-wrap justify-content-center my-3 my-md-0">
                        @if($web_config['social_media'])
                            @foreach ($web_config['social_media'] as $item)
                                @if ($item->name == "twitter")
                                    <a class="modern-social-btn" target="_blank" href="{{$item->link}}">
                                        <svg xmlns="http://www.w3.org/2000/svg" x="0px" y="0px" width="16" height="16" viewBox="0 0 24 24">
                                            <g opacity=".3"><polygon fill="#555" fill-rule="evenodd" points="16.002,19 6.208,5 8.255,5 18.035,19" clip-rule="evenodd"></polygon><polygon fill="#555" points="8.776,4 4.288,4 15.481,20 19.953,20 8.776,4"></polygon></g><polygon fill="#555" fill-rule="evenodd" points="10.13,12.36 11.32,14.04 5.38,21 2.74,21" clip-rule="evenodd"></polygon><polygon fill="#555" fill-rule="evenodd" points="20.74,3 13.78,11.16 12.6,9.47 18.14,3" clip-rule="evenodd"></polygon><path d="M8.255,5l9.779,14h-2.032L6.208,5H8.255 M9.298,3h-6.93l12.593,18h6.91L9.298,3L9.298,3z" fill="currentColor"></path>
                                        </svg>
                                    </a>
                                @else
                                    <a class="modern-social-btn" target="_blank" href="{{$item->link}}">
                                        <i class="{{$item->icon}}" aria-hidden="true"></i>
                                    </a>
                                @endif
                            @endforeach
                        @endif
                    </div>

                    <!-- Bottom Links -->
                    <div class="d-flex align-items-center">
                        <a class="modern-footer-link {{Session::get('direction') === "rtl" ? 'ml-3' : 'mr-3'}}" href="{{route('terms')}}">
                            {{translate('terms_&_conditions')}}
                        </a>
                        <a class="modern-footer-link" href="{{route('privacy-policy')}}">
                            {{translate('privacy_policy')}}
                        </a>
                    </div>

                </div>
            </div>
        </div>

        <!-- Cookie Settings -->
        @php($cookie = $web_config['cookie_setting'] ? json_decode($web_config['cookie_setting']['value'], true):null)
        @if($cookie && $cookie['status']==1)
            <section id="cookie-section"></section>
        @endif
    </footer>
</div>