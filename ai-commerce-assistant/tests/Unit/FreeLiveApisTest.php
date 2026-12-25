<?php

namespace Tests\Unit;

use App\Services\Currency\LiveCurrencyConverter;
use App\Services\ExternalSources\Connectors\DummyJsonCatalogConnector;
use App\Services\ExternalSources\Connectors\SerpApiGoogleShoppingConnector;
use Illuminate\Support\Facades\Cache;
use Illuminate\Support\Facades\Config;
use Illuminate\Support\Facades\Http;
use Tests\TestCase;

class FreeLiveApisTest extends TestCase
{
    public function test_live_currency_converter_fetches_and_caches_rates_when_enabled(): void
    {
        Cache::forget('live_currency_rates_usd_v1');

        Http::fake([
            'https://open.er-api.com/*' => Http::response([
                'result' => 'success',
                'rates' => [
                    'USD' => 1,
                    'SAR' => 3.76,
                    'AED' => 3.6725,
                ],
            ], 200),
        ]);

        $converter = new LiveCurrencyConverter(allowLiveInTests: true);

        $this->assertSame('376.0000', $converter->convert(100, 'USD', 'SAR'));
        $this->assertSame('3.760000', $converter->getRate('USD', 'SAR'));
    }

    public function test_live_currency_converter_falls_back_gracefully_on_http_failure(): void
    {
        Cache::forget('live_currency_rates_usd_v1');

        Http::fake([
            'https://open.er-api.com/*' => Http::response([], 503),
        ]);

        $converter = new LiveCurrencyConverter(allowLiveInTests: true);

        // Falls back to StaticCurrencyConverter (1 USD = 3.75 SAR)
        $this->assertSame('375.0000', $converter->convert(100, 'USD', 'SAR'));
    }

    public function test_dummyjson_connector_translates_arabic_queries_and_normalizes_products(): void
    {
        Cache::flush();

        Http::fake([
            'https://dummyjson.com/products/search*' => Http::response([
                'products' => [
                    [
                        'id' => 121,
                        'title' => 'iPhone 15 Pro',
                        'description' => 'Titanium smartphone',
                        'category' => 'smartphones',
                        'price' => 999.00,
                        'discountPercentage' => 10.0,
                        'rating' => 4.85,
                        'stock' => 25,
                        'brand' => 'Apple',
                        'thumbnail' => 'https://cdn.dummyjson.com/product-images/smartphones/iphone-15-pro/thumbnail.webp',
                        'reviews' => [['rating' => 5], ['rating' => 5]],
                    ],
                ],
                'total' => 1,
            ], 200),
        ]);

        $connector = new DummyJsonCatalogConnector();

        $this->assertSame('iphone', $connector->translateQuery('ايفون'));
        $this->assertSame('watch', $connector->translateQuery('ساعة'));

        $results = $connector->search('ايفون');
        $this->assertCount(1, $results);
        $this->assertSame('dummyjson', $results[0]->source);
        $this->assertSame('121', $results[0]->externalId);
        $this->assertSame('iPhone 15 Pro', $results[0]->title);
        $this->assertSame(999.0, $results[0]->price);
        $this->assertSame('Apple', $results[0]->brand);
        $this->assertSame('https://cdn.dummyjson.com/product-images/smartphones/iphone-15-pro/thumbnail.webp', $results[0]->imageUrl);
        $this->assertTrue($results[0]->isAvailable);
    }

    public function test_serpapi_google_shopping_maps_saudi_stores_and_normalizes_results(): void
    {
        Cache::flush();
        Config::set('services.serpapi.api_key', 'test_serpapi_key_123');
        Config::set('services.serpapi.gl', 'sa');

        Http::fake([
            'https://serpapi.com/search.json*' => Http::response([
                'shopping_results' => [
                    [
                        'product_id' => '99887766',
                        'title' => 'Apple iPhone 15 Pro 256GB Natural Titanium',
                        'source' => 'noon',
                        'price' => '4,599.00 ر.س',
                        'extracted_price' => 4599.00,
                        'extracted_old_price' => 4999.00,
                        'link' => 'https://www.noon.com/saudi-en/iphone-15-pro',
                        'thumbnail' => 'https://f.nooncdn.com/p/iphone15pro.jpg',
                        'rating' => 4.9,
                        'reviews' => 210,
                    ],
                    [
                        'product_id' => '55443322',
                        'title' => 'Apple iPhone 15 Pro 256GB',
                        'source' => 'Jarir Bookstore',
                        'price' => '4,699.00 SAR',
                        'extracted_price' => 4699.00,
                        'link' => 'https://www.jarir.com/iphone-15-pro.html',
                        'thumbnail' => 'https://ak-asset.jarir.com/iphone15pro.jpg',
                        'rating' => 4.8,
                        'reviews' => 85,
                    ],
                ],
            ], 200),
        ]);

        $connector = new SerpApiGoogleShoppingConnector();
        $this->assertTrue($connector->isConfigured());

        $results = $connector->search('iPhone 15 Pro');
        $this->assertCount(2, $results);

        $this->assertSame('noon', $results[0]->source);
        $this->assertSame('SAR', $results[0]->currency);
        $this->assertSame(4599.0, $results[0]->price);
        $this->assertSame(4999.0, $results[0]->originalPrice);
        $this->assertSame('https://www.noon.com/saudi-en/iphone-15-pro', $results[0]->url);
        $this->assertTrue($results[0]->authenticityGuaranteed);

        $this->assertSame('jarir', $results[1]->source);
        $this->assertSame('SAR', $results[1]->currency);
        $this->assertSame(4699.0, $results[1]->price);
    }
}
