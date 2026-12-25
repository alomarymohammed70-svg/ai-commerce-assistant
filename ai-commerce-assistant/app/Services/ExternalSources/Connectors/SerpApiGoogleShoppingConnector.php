<?php

namespace App\Services\ExternalSources\Connectors;

use App\DTOs\ExternalSources\ExternalProductDto;
use Illuminate\Support\Facades\Cache;
use Throwable;

/**
 * Live Google Shopping connector powered by SerpApi (https://serpapi.com).
 * Retrieves real-time prices, HD images, ratings, and direct store links from
 * Noon, Jarir Bookstore, Amazon.sa, eXtra, and other regional retailers without anti-bot blocks.
 */
class SerpApiGoogleShoppingConnector extends AbstractSourceConnector
{
    protected string $baseUrl = 'https://serpapi.com';

    protected int $timeoutSeconds = 12;

    public function getSourceIdentifier(): string
    {
        return 'google_shopping';
    }

    public function isConfigured(): bool
    {
        return ! empty(trim((string) config('services.serpapi.api_key', '')));
    }

    protected function getHeaders(): array
    {
        return [
            'User-Agent' => 'AI-Commerce-Assistant/1.0',
        ];
    }

    /**
     * Search Google Shopping via SerpApi and return normalized DTOs.
     *
     * @param string $query
     * @param array<string, mixed> $parameters
     * @return array<int, ExternalProductDto>
     */
    public function search(string $query, array $parameters = []): array
    {
        $apiKey = trim((string) config('services.serpapi.api_key', ''));
        $cleanQuery = trim($query);
        if ($apiKey === '' || $cleanQuery === '') {
            return [];
        }

        $limit = min(40, max(1, (int) ($parameters['limit'] ?? 15)));
        $gl = strtolower(trim((string) ($parameters['gl'] ?? config('services.serpapi.gl', 'sa'))));
        $defaultHl = preg_match('/\p{Arabic}/u', $cleanQuery) ? 'ar' : (string) config('services.serpapi.hl', 'en');
        $hl = strtolower(trim((string) ($parameters['hl'] ?? $defaultHl)));
        $cacheTtl = max(60, (int) config('services.serpapi.cache_ttl', 3600));

        $cacheKey = 'serpapi_gshopping_' . md5("{$cleanQuery}_{$gl}_{$hl}_{$limit}");

        $rawItems = Cache::remember($cacheKey, $cacheTtl, function () use ($cleanQuery, $gl, $hl, $apiKey) {
            try {
                $response = $this->createHttpClient()->get('/search.json', [
                    'engine' => 'google_shopping',
                    'q' => $cleanQuery,
                    'gl' => $gl,
                    'hl' => $hl,
                    'api_key' => $apiKey,
                ]);

                if (! $response->successful()) {
                    return [];
                }

                $results = $response->json('shopping_results');

                return is_array($results) ? $results : [];
            } catch (Throwable $e) {
                $this->logFailure('search', $e);

                return [];
            }
        });

        $sliced = array_slice($rawItems, 0, $limit);

        return array_values(array_map(
            fn (array $item): ExternalProductDto => $this->normalizeProduct($item, $gl),
            $sliced
        ));
    }

    public function fetchDetails(string $externalProductId): ?ExternalProductDto
    {
        return null;
    }

    public function checkHealth(): bool
    {
        $apiKey = trim((string) config('services.serpapi.api_key', ''));
        if ($apiKey === '') {
            return false;
        }

        try {
            $response = $this->createHttpClient()->get('/account.json', [
                'api_key' => $apiKey,
            ]);

            return $response->successful();
        } catch (Throwable $e) {
            $this->logFailure('checkHealth', $e);

            return false;
        }
    }

    /**
     * Format Google Shopping results into eBay-compatible itemSummaries
     * so MarketResearchService can ingest and display them seamlessly.
     *
     * @return array<int, array<string, mixed>>
     */
    public function searchAsEbaySummaries(string $query, int $limit = 15): array
    {
        $dtos = $this->search($query, ['limit' => $limit]);

        return array_map(function (ExternalProductDto $dto): array {
            $reviewsCount = max(1, $dto->reviewsCount ?? 1);
            $ratingPct = $dto->rating !== null
                ? number_format(min(99.9, max(80.0, ($dto->rating / 5) * 100)), 1, '.', '')
                : '97.0';

            return [
                'itemId' => $dto->externalId,
                'title' => $dto->title,
                'price' => [
                    'value' => number_format($dto->price, 2, '.', ''),
                    'currency' => $dto->currency,
                ],
                'condition' => ucfirst((string) ($dto->condition ?: 'New')),
                'itemWebUrl' => $dto->url,
                'image' => [
                    'imageUrl' => $dto->imageUrl ?? '',
                ],
                'seller' => [
                    'username' => $dto->supplierName ?: $dto->source,
                    'feedbackPercentage' => $ratingPct,
                    'feedbackScore' => $reviewsCount,
                ],
                'shippingOptions' => [
                    [
                        'shippingCost' => [
                            'value' => '0.00',
                            'currency' => $dto->currency,
                        ],
                    ],
                ],
                'categories' => [
                    [
                        'categoryId' => '1',
                        'categoryName' => 'Google Shopping',
                    ],
                ],
                '_resolved_source_code' => $dto->source,
                '_resolved_store_name' => $dto->supplierName,
            ];
        }, $dtos);
    }

    protected function normalizeProduct(array $rawItem, string $gl = 'sa'): ExternalProductDto
    {
        $title = trim((string) ($rawItem['title'] ?? 'Product'));
        $storeName = trim((string) ($rawItem['source'] ?? 'Google Shopping'));
        $sourceCode = $this->mapStoreNameToCode($storeName);

        $price = isset($rawItem['extracted_price'])
            ? (float) $rawItem['extracted_price']
            : $this->parsePriceString((string) ($rawItem['price'] ?? '0'));

        $oldPrice = isset($rawItem['extracted_old_price'])
            ? (float) $rawItem['extracted_old_price']
            : null;

        $currency = $this->detectCurrency((string) ($rawItem['price'] ?? ''), $gl);
        $productId = (string) ($rawItem['product_id'] ?? md5($storeName . '|' . $title));
        $externalId = 'SERP-' . strtoupper($sourceCode) . '-' . substr(md5($productId), 0, 12);

        $url = (string) ($rawItem['link'] ?? $rawItem['product_link'] ?? ('https://www.google.com/search?tbm=shop&q=' . urlencode($title)));
        $imageUrl = isset($rawItem['thumbnail']) ? (string) $rawItem['thumbnail'] : null;
        $rating = isset($rawItem['rating']) ? (float) $rawItem['rating'] : null;
        $reviews = isset($rawItem['reviews']) ? (int) $rawItem['reviews'] : 0;

        $rawCondition = strtolower((string) ($rawItem['second_hand_condition'] ?? 'new'));
        $condition = match (true) {
            str_contains($rawCondition, 'used'), str_contains($rawCondition, 'pre-owned') => 'used',
            str_contains($rawCondition, 'refurbished') => 'refurbished',
            default => 'new',
        };

        return new ExternalProductDto(
            source: $sourceCode,
            externalId: $externalId,
            title: $title,
            price: $price,
            currency: $currency,
            url: $url,
            description: isset($rawItem['snippet']) ? (string) $rawItem['snippet'] : ($rawItem['delivery'] ?? null),
            brand: null,
            originalPrice: $oldPrice,
            rating: $rating,
            reviewsCount: $reviews,
            supplierName: $storeName,
            minOrderQuantity: 1,
            imageUrl: $imageUrl,
            isAvailable: $price > 0,
            categorySlug: null,
            condition: $condition,
            authenticityGuaranteed: in_array($sourceCode, ['noon', 'jarir', 'extra', 'amazon'], true),
            sellerRating: $rating !== null ? round(min(99.9, ($rating / 5) * 100), 1) : null,
            affiliateUrl: $url,
            rawPayload: $rawItem,
        );
    }

    public function mapStoreNameToCode(string $storeName): string
    {
        $lower = mb_strtolower($storeName);

        return match (true) {
            str_contains($lower, 'noon') || str_contains($lower, 'نون') => 'noon',
            str_contains($lower, 'jarir') || str_contains($lower, 'جرير') => 'jarir',
            str_contains($lower, 'extra') || str_contains($lower, 'إكسترا') || str_contains($lower, 'اكسترا') => 'extra',
            str_contains($lower, 'amazon') || str_contains($lower, 'أمازون') || str_contains($lower, 'امازون') => 'amazon',
            str_contains($lower, 'ebay') => 'ebay',
            str_contains($lower, 'aliexpress') => 'aliexpress',
            str_contains($lower, 'alibaba') => 'alibaba',
            default => 'google_shopping',
        };
    }

    protected function detectCurrency(string $priceStr, string $gl): string
    {
        if (str_contains($priceStr, 'SAR') || str_contains($priceStr, 'ر.س')) {
            return 'SAR';
        }
        if (str_contains($priceStr, 'AED') || str_contains($priceStr, 'د.إ')) {
            return 'AED';
        }
        if (str_contains($priceStr, '$') || str_contains($priceStr, 'USD')) {
            return 'USD';
        }
        if (str_contains($priceStr, '€') || str_contains($priceStr, 'EUR')) {
            return 'EUR';
        }

        return match ($gl) {
            'sa' => 'SAR',
            'ae' => 'AED',
            default => 'USD',
        };
    }

    protected function parsePriceString(string $priceStr): float
    {
        $cleaned = preg_replace('/[^0-9.]/', '', str_replace(',', '', $priceStr));

        return $cleaned !== '' ? (float) $cleaned : 0.0;
    }
}
