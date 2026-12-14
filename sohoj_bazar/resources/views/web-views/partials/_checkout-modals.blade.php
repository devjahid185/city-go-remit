(cd "$(git rev-parse --show-toplevel)" && git apply --3way <<'EOF'
diff --git a/resources/views/web-views/partials/_checkout-modals.blade.php b/resources/views/web-views/partials/_checkout-modals.blade.php
--- a/resources/views/web-views/partials/_checkout-modals.blade.php
+++ b/resources/views/web-views/partials/_checkout-modals.blade.php
@@ -0,0 +1,135 @@
+<!-- wallet modal -->
+@if(auth('customer')->check() && $wallet_status==1)
+  <div class="modal fade" id="wallet_submit_button" aria-labelledby="exampleModalLongTitle" aria-hidden="true">
+    <div class="modal-dialog" role="document">
+      <div class="modal-content">
+        <div class="modal-header">
+          <h5 class="modal-title" id="exampleModalLongTitle">{{ translate('wallet_payment')}}</h5>
+          <button type="button" class="close" data-dismiss="modal" aria-label="Close">
+            <span aria-hidden="true">&times;</span>
+          </button>
+        </div>
+        @php($customer_balance = auth('customer')->user()->wallet_balance)
+        @php($remain_balance = $customer_balance - $amount)
+        <form action="{{route('checkout-complete-wallet')}}" method="get" class="needs-validation">
+            @csrf
+            <div class="modal-body">
+                <div class="form-row">
+                    <div class="form-group col-12">
+                        <label for="">{{ translate('your_current_balance')}}</label>
+                        <input class="form-control" type="text" value="{{\App\CPU\Helpers::currency_converter($customer_balance)}}" readonly>
+                    </div>
+                </div>
+
+                <div class="form-row">
+                    <div class="form-group col-12">
+                        <label for="">{{ translate('order_amount')}}</label>
+                        <input class="form-control" type="text" value="{{\App\CPU\Helpers::currency_converter($amount)}}" readonly>
+                    </div>
+                </div>
+                <div class="form-row">
+                    <div class="form-group col-12">
+                        <label for="">{{ translate('remaining_balance')}}</label>
+                        <input class="form-control" type="text" value="{{\App\CPU\Helpers::currency_converter($remain_balance)}}" readonly>
+                        @if ($remain_balance<0)
+                        <label class="__color-crimson">{{ translate('you_do_not_have_sufficient_balance_for_pay_this_order!!')}}</label>
+                        @endif
+                    </div>
+                </div>
+
+            </div>
+            <div class="modal-footer">
+            <button type="button" class="btn btn-secondary" data-dismiss="modal">{{ translate('close')}}</button>
+            <button type="submit" class="btn btn--primary" {{$remain_balance>0? '':'disabled'}}>{{ translate('submit')}}</button>
+            </div>
+        </form>
+      </div>
+    </div>
+  </div>
+@endif
+
+<!-- offline payment modal -->
+<div class="modal fade" id="offline_payment_submit_button" aria-labelledby="exampleModalLongTitle" aria-hidden="true">
+<div class="modal-dialog" role="document">
+  <div class="modal-content">
+    <div class="modal-header">
+      <h5 class="modal-title" id="exampleModalLongTitle">{{translate('offline_payment')}}</h5>
+      <button type="button" class="close" data-dismiss="modal" aria-label="Close">
+        <span aria-hidden="true">&times;</span>
+      </button>
+    </div>
+    <form action="{{route('offline-payment-checkout-complete')}}" method="post" class="needs-validation">
+        @csrf
+        <div class="modal-body">
+            <div class="form-row">
+                <div class="form-group col-12">
+                    <label for="">{{translate('payment_by')}}</label>
+                    <input class="form-control" type="text" name="payment_by" required>
+                </div>
+            </div>
+            <div class="form-row">
+                <div class="form-group col-12">
+                    <label for="">{{translate('transaction_ID')}}</label>
+                    <input class="form-control" type="text" name="transaction_ref" required>
+                </div>
+            </div>
+            <div class="form-row">
+                <div class="form-group col-12">
+                    <label for="">{{translate('payment_note')}}</label>
+                    <textarea name="payment_note" id="" class="form-control"></textarea>
+                </div>
+            </div>
+        </div>
+        <div class="modal-footer">
+            <input type="hidden" value="offline_payment" name="payment_method">
+        <button type="button" class="btn btn-secondary" data-dismiss="modal">{{translate('close')}}</button>
+        <button type="submit" class="btn btn--primary">{{translate('submit')}}</button>
+        </div>
+    </form>
+  </div>
+</div>
+</div>
+
+<div class="modal fade" id="pay_offline_modal" aria-labelledby="exampleModalLongTitle" aria-hidden="true">
+<div class="modal-dialog modal-lg" role="document">
+    <div class="modal-content">
+        <div class="modal-header border-0">
+            <button type="button" class="close" data-dismiss="modal" aria-label="Close">
+                <span aria-hidden="true">&times;</span>
+            </button>
+
+        </div>
+        <form action="{{route('offline-payment-checkout-complete')}}" method="post" class="needs-validation">
+            @csrf
+            <div class="modal-body">
+
+                <div class="text-center px-5">
+                    <img src="{{ asset('public/assets/front-end/img/offline-payments.png') }}" alt="">
+                    <p class="py-2">
+                        {{ translate('pay_your_bill_using_any_of_the_payment_method_below_and_input_the_required_information_in_the_form') }}
+                    </p>
+                </div>
+
+                <div class="">
+
+                    <select class="form-control" id="pay_offline_method" name="payment_by" required>
+                        <option value="">{{ translate('select_Payment_Method') }}</option>
+                        @foreach ($offline_payment_methods as $method)
+                        <option value="{{ $method->id }}">{{ translate('payment_Method') }} :
+                            {{ $method->method_name }}</option>
+                        @endforeach
+                    </select>
+                </div>
+
+                <div class="" id="method-filed__div">
+                    <div class="text-center py-5">
+                        <img class="pt-5"
+                            src="{{ asset('public/assets/front-end/img/offline-payments-vectors.png') }}" alt="">
+                        <p class="py-2 pb-5 text-muted">{{ translate('select_a_payment_method first') }}</p>
+                    </div>
+                </div>
+            </div>
+        </form>
+    </div>
+</div>
+</div>
EOF
)