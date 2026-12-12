<?php
declare(strict_types=1);
const TOP_UP_PESOS = 100.0;
const TOP_UP_COINS = 100.0;
const CASH_OUT_COINS = 100.0;
const CASH_OUT_PESOS = 100.0;
function top_up_coins(float $pesos): float { return round($pesos,2); }
function cash_out_pesos(float $coins): float { return round($coins,2); }
function service_fee(float $runnerFee): float { return max(5.0,round($runnerFee * .10,2)); }
