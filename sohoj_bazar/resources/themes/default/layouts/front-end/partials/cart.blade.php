<style>
    /* Modern Cart Dropdown Styling */
    .modern-cart-dropdown {
        border: none !important;
        border-radius: 16px !important;
        box-shadow: 0 10px 40px rgba(0,0,0,0.1) !important;
        padding: 0 !important;
        overflow: hidden;
    }
    .modern-cart-item {
        transition: all 0.2s ease;
        border-bottom: 1px solid #f1f5f9;
        padding: 15px;
    }
    .modern-cart-item:hover {
        background-color: #f8fafc;
    }
    .modern-cart-item:last-child {
        border-bottom: none;
    }
    .modern-cart-img {
        border-radius: 8px;
        border: 1px solid #e2e8f0;
        object-fit: cover;
        background: #fff;
    }
    .modern-remove-btn {
        background: #fee2e2;
        color: #ef4444;
        border: none;
        width: 26px;
        height: 26px;
        border-radius: 50%;
        display: flex;
        align-items: center;
        justify-content: center;
        font-size: 12px;
        transition: all 0.2s ease;
        cursor: pointer;
        z-index: 10;
    }
    .modern-remove-btn:hover {
        background: #ef4444;
        color: #fff;
        transform: scale(1.1);
    }
    .modern-cart-actions .btn {
        border-radius: 50px;
        font-weight: 700;
        padding: 10px 15px;
        transition: all 0.3s ease;
    }
    .modern-cart-actions .btn:hover {
        transform: translateY(-2px);
    }
    .modern-empty-cart {
        padding: 40px 20px;
        text-align: center;
    }
</style>

<div class="navbar-tool dropdown {{Session::get('direction') === "rtl" ? 'mr-md-3' : 'ml-md-3'}}" style="margin-{{Session::get('direction') === "rtl" ? 'left' : 'right'}}: 6px">
    
    <!-- Cart Icon Button -->
    <a class="modern-icon-btn dropdown-toggle" href="{{route('shop-cart')}}" style="text-decoration: none;">
        <span class="modern-badge">
            @php($cart=\App\CPU\CartManager::get_cart())
            {{$cart->count()}}
        </span>
        <i class="fa fa-shopping-cart"></i>
    </a>
    
    <!-- Cart Text & Total -->
    <a class="d-none d-xl-flex flex-column justify-content-center text-decoration-none {{Session::get('direction') === "rtl" ? 'mr-2' : 'ml-2'}}" href="{{route('shop-cart')}}">
        <small class="text-muted" style="font-size: 11px; font-weight: 600; line-height: 1;">{{translate('my_cart')}}</small>
        <strong style="font-size: 14px; font-weight: 800; color: #1e293b;">
            {{\App\CPU\Helpers::currency_converter(\App\CPU\CartManager::cart_total_applied_discount(\App\CPU\CartManager::get_cart()))}}
        </strong>
    </a>
    
    <!-- Cart Dropdown Menu -->
    <div class="dropdown-menu dropdown-menu-{{Session::get('direction') === "rtl" ? 'left' : 'right'}} modern-cart-dropdown __w-20rem">
        <div class="widget widget-cart">
            @if($cart->count() > 0)
                <div class="__h-15rem" data-simplebar data-simplebar-auto-hide="false" style="max-height: 320px; overflow-y: auto; overflow-x: hidden;">
                    @php($sub_total=0)
                    @php($total_tax=0)
                    @foreach($cart as $cartItem)
                        @php($product=\App\Model\Product::find($cartItem['product_id']))
                        <div class="modern-cart-item position-relative">
                            
                            <!-- Remove Button -->
                            <button class="modern-remove-btn position-absolute" style="top: 15px; {{Session::get('direction') === "rtl" ? 'left' : 'right'}}: 15px;" type="button" onclick="removeFromCart({{ $cartItem['id'] }})" aria-label="Remove">
                                <i class="fa fa-times"></i>
                            </button>
                            
                            <div class="d-flex align-items-center">
                                <!-- Product Image -->
                                <a class="d-block {{Session::get('direction') === "rtl" ? 'ml-3' : 'mr-3'}} position-relative overflow-hidden flex-shrink-0" href="{{route('product',$cartItem['slug'])}}">
                                    <img width="65" height="65" class="modern-cart-img {{ $product->status == 0 ? 'blur-section' : '' }}"
                                         onerror="this.src='{{asset('public/assets/front-end/img/image-place-holder.png')}}'"
                                         src="{{\App\CPU\ProductManager::product_image_path('thumbnail')}}/{{$cartItem['thumbnail']}}"
                                         alt="Product"/>
                                    @if ($product->status == 0)
                                        <span class="badge badge-danger position-absolute" style="top: 50%; left: 50%; transform: translate(-50%, -50%); font-size: 10px; width: 100%; text-align: center;">
                                            {{ translate('N/A') }}
                                        </span>
                                    @endif
                                </a>
                                
                                <!-- Product Details -->
                                <div class="media-body {{ $product->status == 0 ? 'blur-section' : '' }}" style="width: calc(100% - 90px); padding-{{Session::get('direction') === "rtl" ? 'left' : 'right'}}: 20px;">
                                    <h6 class="mb-1" style="font-size: 14px; font-weight: 700; line-height: 1.3;">
                                        <a href="{{route('product',$cartItem['slug'])}}" class="text-dark text-decoration-none" style="display: block; white-space: nowrap; overflow: hidden; text-overflow: ellipsis;">
                                            {{$cartItem['name']}}
                                        </a>
                                    </h6>
                                    
                                    <div class="d-flex flex-wrap" style="gap: 4px; margin-bottom: 6px;">
                                        @foreach(json_decode($cartItem['variations'],true) as $key =>$variation)
                                            <span class="badge bg-light text-muted border" style="font-size: 11px; font-weight: 600;">{{$key}}: {{$variation}}</span>
                                        @endforeach
                                    </div>
                                    
                                    <div class="d-flex align-items-center justify-content-between mt-1">
                                        <span class="text-muted font-weight-bold" style="font-size: 12px;">x {{$cartItem['quantity']}}</span>
                                        <span class="font-weight-bold" style="color: {{$web_config['primary_color']}}; font-size: 15px;">
                                            {{\App\CPU\Helpers::currency_converter(($cartItem['price']-$cartItem['discount'])*$cartItem['quantity'])}}
                                        </span>
                                    </div>
                                </div>
                            </div>
                        </div>
                        @php($sub_total+=($cartItem['price']-$cartItem['discount'])*$cartItem['quantity'])
                        @php($total_tax+=$cartItem['tax']*$cartItem['quantity'])
                    @endforeach
                </div>
                
                <!-- Cart Footer Actions -->
                <div class="bg-light modern-cart-actions p-3 border-top">
                    <div class="d-flex flex-wrap justify-content-between align-items-center mb-3 px-1">
                        <span class="text-muted font-weight-bold" style="font-size: 14px;">{{translate('subtotal')}}:</span>
                        <span class="font-weight-bold" style="color: {{$web_config['primary_color']}}; font-size: 18px;">
                             {{\App\CPU\Helpers::currency_converter($sub_total)}}
                        </span>
                    </div>
                    
                    <div class="d-flex gap-2 w-100" style="gap: 10px;">
                        <a class="btn btn-outline-secondary btn-sm flex-fill d-flex align-items-center justify-content-center" href="{{route('shop-cart')}}" style="border-width: 2px;">
                            {{translate('expand_cart')}}
                        </a>
                        <a class="btn btn-sm flex-fill d-flex align-items-center justify-content-center" href="{{route('shop-cart')}}" style="background: {{$web_config['primary_color']}}; color: #fff; box-shadow: 0 4px 15px {{$web_config['primary_color']}}40;">
                            {{translate('checkout')}} <i class="fa fa-arrow-{{Session::get('direction') === "rtl" ? 'left' : 'right'}} mx-1"></i>
                        </a>
                    </div>
                </div>
            @else
                <!-- Empty Cart State -->
                <div class="modern-empty-cart">
                    <div class="mb-3">
                        <div class="d-inline-flex align-items-center justify-content-center" style="width: 70px; height: 70px; background: #f1f5f9; border-radius: 50%;">
                            <i class="fa fa-shopping-basket" style="font-size: 30px; color: #cbd5e1;"></i>
                        </div>
                    </div>
                    <h6 class="text-muted font-weight-bold m-0" style="font-size: 15px;">{{ translate('empty_Cart')}}</h6>
                </div>
            @endif
        </div>
    </div>
</div>