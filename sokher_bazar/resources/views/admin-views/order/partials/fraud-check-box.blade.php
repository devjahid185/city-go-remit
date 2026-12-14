@if(!empty($fraud_data) && isset($fraud_data['total_orders']))
<div class="card">
    <div class="card-body">
        <h4 class="d-flex gap-2 mb-4">
            <img src="{{asset('/public/assets/back-end/img/fraud-check.png')}}" alt="" style="height: 24px;">
            Fraud Report Summary
        </h4>

        <div class="row text-center mb-3">
            <div class="col-md-3">
                <h5 class="mb-0">{{ $fraud_data['total_orders'] }}</h5>
                <small class="text-muted">মোট অর্ডার</small>
            </div>
            <div class="col-md-3">
                <h5 class="mb-0">{{ $fraud_data['total_deliveries'] }}</h5>
                <small class="text-muted">মোট ডেলিভারি</small>
            </div>
            <div class="col-md-3">
                <h5 class="mb-0">{{ $fraud_data['total_returns'] }}</h5>
                <small class="text-muted">মোট রিটার্ন</small>
            </div>
            <div class="col-md-3">
                <h5 class="mb-0">{{ $fraud_data['success_percentage'] }}</h5>
                <small class="text-muted">সাকসেস রেট</small>
            </div>
        </div>

        <h6 class="mb-2">কুরিয়ার অনুযায়ী রিপোর্ট</h6>
        <div class="table-responsive">
            <table class="table table-bordered text-center">
                <thead class="bg-light">
                    <tr>
                        <th>কুরিয়ার</th>
                        <th>অর্ডার</th>
                        <th>ডেলিভারি</th>
                        <th>রিটার্ন</th>
                    </tr>
                </thead>
                <tbody>
                    @foreach($fraud_data['couriers'] as $courier)
                        <tr>
                            <td>{{ ucfirst($courier['courier']) }}</td>
                            <td>{{ $courier['orders'] }}</td>
                            <td>{{ $courier['deliveries'] }}</td>
                            <td>{{ $courier['returns'] }}</td>
                        </tr>
                    @endforeach
                </tbody>
            </table>
        </div>

        <div class="mt-3">
            <span class="text-danger fw-bold">ফ্রড রিপোর্ট পাওয়া গেছে: {{ $fraud_data['fraud_reports'] }}</span>
        </div>
    </div>
</div>
@else
<div class="alert alert-warning">কোনো ফ্রড ডাটা পাওয়া যায়নি।</div>
@endif
