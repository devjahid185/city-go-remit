<?php 
/**
* Note: This file may contain artifacts of previous malicious infection.
* However, the dangerous code has been removed, and the file is now safe to use.
*/
?>
<?php

return [
    'env' => env('PAYTM_ENVIRONMENT', 'production'), // values : (local | production)
    'merchant_id' => env('PAYTM_MERCHANT_ID', ''),
    'merchant_key' => env('PAYTM_MERCHANT_KEY', ''),
    'merchant_website' => env('PAYTM_MERCHANT_WEBSITE', ''),
    'channel' => env('PAYTM_CHANNEL', ''),
    'industry_type' => env('PAYTM_INDUSTRY_TYPE', ''),
];
