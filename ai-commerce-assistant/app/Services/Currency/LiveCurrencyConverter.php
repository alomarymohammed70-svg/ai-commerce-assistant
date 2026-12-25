<?php

namespace App\Services\Currency;

use App\Contracts\Currency\CurrencyConverterInterface;
use Illuminate\Support\Facades\Cache;
use Illuminate\Support\Facades\Http;
use Illuminate\Support\Facades\Log;
use Throwable;

/**
 * Live currency converter backed by the free zero-key ExchangeRate-API
 * (https://open.er-api.com/v6/latest/USD), cached for 6 hours, with
 * automatic fallback to StaticCurrencyConverter when offline or in tests.
 */
class LiveCurrencyConverter implements CurrencyConverterInterface
{
    protected const CACHE_KEY = 'live_currency_rates_usd_v1';
    protected const CACHE_TTL_SECONDS = 21600; // 6 hours
    protected const API_URL = 'https://open.er-api.com/v6/latest/USD';

    public function __construct(
        protected ?StaticCurrencyConverter $fallback = null,
        protected bool $allowLiveInTests = false
    ) {
        $this->fallback ??= new StaticCurrencyConverter();
    }

    public function convert(string|float $amount, string $fromCurrency, string $toCurrency): string
    {
        $from = strtoupper(trim($fromCurrency));
        $to = strtoupper(trim($toCurrency));
        $amountFloat = (float) $amount;

        if ($from === $to) {
            return number_format($amountFloat, 4, '.', '');
        }

        $rates = $this->getUsdRates();
        if (isset($rates[$from], $rates[$to]) && (float) $rates[$from] > 0) {
            $converted = ($amountFloat / (float) $rates[$from]) * (float) $rates[$to];

            return number_format(round($converted, 4), 4, '.', '');
        }

        return $this->fallback->convert($amount, $from, $to);
    }

    public function getRate(string $fromCurrency, string $toCurrency): string
    {
        $from = strtoupper(trim($fromCurrency));
        $to = strtoupper(trim($toCurrency));

        if ($from === $to) {
            return '1.000000';
        }

        $rates = $this->getUsdRates();
        if (isset($rates[$from], $rates[$to]) && (float) $rates[$from] > 0) {
            $rate = (float) $rates[$to] / (float) $rates[$from];

            return number_format(round($rate, 8), 6, '.', '');
        }

        return $this->fallback->getRate($from, $to);
    }

    /**
     * Fetch live USD-based rates from cache or open.er-api.com.
     *
     * @return array<string, float|int>
     */
    protected function getUsdRates(): array
    {
        if (app()->runningUnitTests() && ! $this->allowLiveInTests) {
            return [];
        }

        try {
            $cached = Cache::get(self::CACHE_KEY);
            if (is_array($cached) && ! empty($cached)) {
                return $cached;
            }

            $response = Http::timeout(4)->acceptJson()->get(self::API_URL);
            if ($response->successful()) {
                $rates = $response->json('rates');
                if (is_array($rates) && isset($rates['USD'], $rates['SAR'])) {
                    Cache::put(self::CACHE_KEY, $rates, self::CACHE_TTL_SECONDS);

                    return $rates;
                }
            }
        } catch (Throwable $e) {
            Log::warning('LiveCurrencyConverter fallback triggered: ' . $e->getMessage());
        }

        return [];
    }
}
