<?php

namespace App\Services\ExternalSources\Connectors;

use App\DTOs\ExternalSources\ExternalProductDto;
use Illuminate\Support\Facades\Cache;
use Throwable;

/**
 * Free zero-key live catalog connector powered by DummyJSON (https://dummyjson.com/products).
 * Supplies real HD CDN product images, brands, ratings, stock, and pricing for development,
 * benchmarking, and catalog enrichment without paid API keys.
 */
class DummyJsonCatalogConnector extends AbstractSourceConnector
{
    protected string $baseUrl = 'https://dummyjson.com';

    protected int $timeoutSeconds = 6;

    /**
     * Common Arabic-to-English commerce search keywords so Arabic queries
     * seamlessly match global product catalogs.
     *
     * @var array<string, string>
     */
    protected array $arabicKeywordMap = [
        'ايفون' => 'iphone',
        'آيفون' => 'iphone',
        'جوال' => 'phone',
        'هاتف' => 'smartphone',
        'موبايل' => 'smartphone',
        'سامسونج' => 'samsung',
        'لابتوب' => 'laptop',
        'كمبيوتر' => 'laptop',
        'ماك بوك' => 'macbook',
        'ساعة' => 'watch',
        'ساعات' => 'watch',
        'سماعة' => 'headphones',
        'سماعات' => 'headphones',
        'ايربودز' => 'airpods',
        'عطر' => 'perfume',
        'عطور' => 'perfume',
        'حذاء' => 'shoes',
        'احذية' => 'shoes',
        'حقيبة' => 'bag',
        'شنطة' => 'bag',
        'شاشة' => 'monitor',
        'نظارة' => 'sunglasses',
        'نظارات' => 'sunglasses',
        'كاميرا' => 'camera',
        'طابعة' => 'printer',
        'مكياج' => 'beauty',
        'اثاث' => 'furniture',
    ];

    public function getSourceIdentifier(): string
    {
        return 'dummyjson';
    }

    protected function getHeaders(): array
    {
        return [
            'User-Agent' => 'AI-Commerce-Assistant/1.0',
        ];
    }

    public function search(string $query, array $parameters = []): array
    {
        $limit = min(30, max(1, (int) ($parameters['limit'] ?? 10)));
        $normalizedQuery = $this->translateQuery($query);

        $cacheKey = 'dummyjson_search_' . md5($normalizedQuery . '_' . $limit);
        $products = Cache::remember($cacheKey, 900, function () use ($normalizedQuery, $limit) {
            try {
                $response = $this->createHttpClient()->get('/products/search', [
                    'q' => $normalizedQuery,
                    'limit' => $limit,
                ]);

                if (! $response->successful()) {
                    return [];
                }

                $items = $response->json('products');

                return is_array($items) ? $items : [];
            } catch (Throwable $e) {
                $this->logFailure('search', $e);

                return [];
            }
        });

        return array_values(array_map(
            fn (array $item): ExternalProductDto => $this->normalizeProduct($item),
            $products
        ));
    }

    public function fetchDetails(string $externalProductId): ?ExternalProductDto
    {
        $cleanId = preg_replace('/[^0-9]/', '', $externalProductId);
        if (empty($cleanId)) {
            return null;
        }

        try {
            $response = $this->createHttpClient()->get("/products/{$cleanId}");
            if (! $response->successful()) {
                return null;
            }

            $data = $response->json();
            if (! is_array($data) || empty($data['id'])) {
                return null;
            }

            return $this->normalizeProduct($data);
        } catch (Throwable $e) {
            $this->logFailure('fetchDetails', $e);

            return null;
        }
    }

    public function checkHealth(): bool
    {
        try {
            $response = $this->createHttpClient()->get('/products', ['limit' => 1]);

            return $response->successful() && is_array($response->json('products'));
        } catch (Throwable $e) {
            $this->logFailure('checkHealth', $e);

            return false;
        }
    }

    /**
     * Fetch live catalog items formatted like eBay Browse API itemSummaries
     * so MockEbayConnector can enrich offline/fallback queries with real HD images and prices.
     *
     * @return array<int, array<string, mixed>>
     */
    public function searchAsEbaySummaries(string $query, int $limit = 6): array
    {
        $dtos = $this->search($query, ['limit' => $limit]);

        return array_map(function (ExternalProductDto $dto): array {
            $reviewsCount = max(10, $dto->reviewsCount ?? 50);
            $ratingPct = $dto->rating !== null
                ? number_format(min(99.9, max(85.0, ($dto->rating / 5) * 100)), 1, '.', '')
                : '98.5';

            return [
                'itemId' => 'v1|LIVE-CAT-' . $dto->externalId . '|0',
                'title' => $dto->title,
                'price' => [
                    'value' => number_format($dto->price, 2, '.', ''),
                    'currency' => $dto->currency,
                ],
                'condition' => 'New',
                'itemWebUrl' => 'https://www.ebay.com/sch/i.html?_nkw=' . urlencode($dto->title),
                'image' => [
                    'imageUrl' => $dto->imageUrl ?? '',
                ],
                'seller' => [
                    'username' => strtolower(preg_replace('/[^a-zA-Z0-9]/', '_', $dto->brand ?: 'global_store')) . '_official',
                    'feedbackPercentage' => $ratingPct,
                    'feedbackScore' => $reviewsCount * 12,
                ],
                'shippingOptions' => [
                    [
                        'shippingCost' => [
                            'value' => '0.00',
                            'currency' => 'USD',
                        ],
                    ],
                ],
                'categories' => [
                    [
                        'categoryId' => '1',
                        'categoryName' => ucfirst((string) ($dto->categorySlug ?: 'Marketplace')),
                    ],
                ],
            ];
        }, $dtos);
    }

    protected function normalizeProduct(array $rawItem): ExternalProductDto
    {
        $price = (float) ($rawItem['price'] ?? 0);
        $discountPct = (float) ($rawItem['discountPercentage'] ?? 0);
        $originalPrice = ($discountPct > 0 && $discountPct < 90)
            ? round($price / (1 - ($discountPct / 100)), 2)
            : null;

        $images = $rawItem['images'] ?? [];
        $imageUrl = $rawItem['thumbnail'] ?? (is_array($images) && ! empty($images) ? $images[0] : null);
        $rating = isset($rawItem['rating']) ? (float) $rawItem['rating'] : null;
        $reviews = isset($rawItem['reviews']) && is_array($rawItem['reviews']) ? count($rawItem['reviews']) : 0;
        $title = (string) ($rawItem['title'] ?? 'Product');

        return new ExternalProductDto(
            source: $this->getSourceIdentifier(),
            externalId: (string) ($rawItem['id'] ?? ''),
            title: $title,
            price: $price,
            currency: 'USD',
            url: 'https://www.google.com/search?q=' . urlencode($title),
            description: isset($rawItem['description']) ? (string) $rawItem['description'] : null,
            brand: isset($rawItem['brand']) ? (string) $rawItem['brand'] : null,
            originalPrice: $originalPrice,
            rating: $rating,
            reviewsCount: $reviews,
            supplierName: isset($rawItem['brand']) ? (string) $rawItem['brand'] : 'Global Catalog',
            minOrderQuantity: (int) ($rawItem['minimumOrderQuantity'] ?? 1),
            imageUrl: is_string($imageUrl) ? $imageUrl : null,
            isAvailable: ((int) ($rawItem['stock'] ?? 1)) > 0,
            categorySlug: isset($rawItem['category']) ? (string) $rawItem['category'] : null,
            condition: 'new',
            authenticityGuaranteed: true,
            sellerRating: $rating !== null ? round(min(99.9, ($rating / 5) * 100), 1) : null,
            affiliateUrl: null,
            rawPayload: $rawItem,
        );
    }

    /**
     * Map common Arabic queries to English search terms for global catalogs.
     */
    public function translateQuery(string $query): string
    {
        $trimmed = trim($query);
        if ($trimmed === '') {
            return '';
        }

        $mapped = $trimmed;
        foreach ($this->arabicKeywordMap as $ar => $en) {
            if (mb_stripos($mapped, $ar) !== false) {
                $mapped = str_ireplace($ar, $en, $mapped);
            }
        }

        // Remove any remaining Arabic characters if we already extracted English keywords
        if (preg_match('/[a-zA-Z0-9]/', $mapped)) {
            $mapped = trim(preg_replace('/\s+/', ' ', preg_replace('/\p{Arabic}+/u', ' ', $mapped)));
        }

        return $mapped !== '' ? $mapped : $trimmed;
    }
}
