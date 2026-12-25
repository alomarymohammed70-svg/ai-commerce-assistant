<?php

namespace App\Providers;

use App\Contracts\Currency\CurrencyConverterInterface;
use App\Models\AIAnalysis;
use App\Models\ProductMetric;
use App\Policies\AIAnalysisPolicy;
use App\Policies\ProductMetricPolicy;
use App\Services\Currency\LiveCurrencyConverter;
use App\Services\ExternalSources\Connectors\DummyJsonCatalogConnector;
use App\Services\ExternalSources\Connectors\SerpApiGoogleShoppingConnector;
use App\Services\ExternalSources\ExternalSourceManager;
use App\Services\ExternalSources\ProductNormalizationService;
use Illuminate\Support\Facades\Gate;
use Illuminate\Support\ServiceProvider;

class AppServiceProvider extends ServiceProvider
{
    /**
     * Register any application services.
     */
    public function register(): void
    {
        $this->app->singleton(ExternalSourceManager::class, function () {
            $manager = new ExternalSourceManager;
            $manager->registerConnector(new DummyJsonCatalogConnector);
            $manager->registerConnector(new SerpApiGoogleShoppingConnector);

            return $manager;
        });

        $this->app->singleton(ProductNormalizationService::class, function () {
            return new ProductNormalizationService;
        });

        $this->app->bind(CurrencyConverterInterface::class, LiveCurrencyConverter::class);
    }

    /**
     * Bootstrap any application services.
     */
    public function boot(): void
    {
        Gate::policy(AIAnalysis::class, AIAnalysisPolicy::class);
        Gate::policy(ProductMetric::class, ProductMetricPolicy::class);
    }
}
