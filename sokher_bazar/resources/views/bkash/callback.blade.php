<!DOCTYPE html>
<html>
<head>
    <title>Confirming Payment...</title>
    <script>
        const paymentId = "{{ $paymentId }}";

        async function checkStatus() {
            try {
                const response = await fetch("{{ url('/api/v4/execute-payment') }}?payment_id=" + paymentId);
                const result = await response.json();

                if (result.success) {
                    // Notify Flutter App
                    window.location.href = "myapp://bkash-payment-success?payment_id=" + paymentId;
                } else {
                    window.location.href = "myapp://bkash-payment-failed?reason=" + (result.message || 'Unknown');
                }
            } catch (e) {
                window.location.href = "myapp://bkash-payment-failed?reason=network";
            }
        }

        checkStatus();
    </script>
</head>
<body>
    <p>Confirming your payment...</p>
</body>
</html>
