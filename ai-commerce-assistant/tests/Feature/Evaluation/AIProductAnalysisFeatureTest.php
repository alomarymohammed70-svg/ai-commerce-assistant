<?php

use App\Models\AIAnalysis;
use App\Models\CanonicalProduct;
use App\Models\Category;
use App\Models\ProductListing;
use App\Models\ProductSource;
use App\Models\User;
use Illuminate\Support\Facades\Cache;

describe('الميزة 3: التحليل الذكي للمنتجات وحماية الخصوصية (AI Analysis API)', function () {

    beforeEach(function () {
        Cache::flush();
        config()->set('ai.default', 'mock');

        $this->user = User::factory()->create();
        $category = Category::factory()->create(['name' => 'ساعات ذكية']);
        $source = ProductSource::factory()->create(['code' => 'ebay']);

        $this->product = CanonicalProduct::create([
            'category_id' => $category->id,
            'name' => 'Garmin Fenix 7 Solar Smartwatch',
            'slug' => 'garmin-fenix-7-solar',
            'brand' => 'Garmin',
            'base_currency' => 'USD',
        ]);

        $this->listing = ProductListing::create([
            'canonical_product_id' => $this->product->id,
            'source_id' => $source->id,
            'category_id' => $category->id,
            'external_id' => 'v1|GARMIN-7|0',
            'title' => 'Garmin Fenix 7 Solar Multisport GPS Watch',
            'price' => 599.99,
            'original_price' => 799.99,
            'currency' => 'USD',
            'is_available' => true,
            'url' => 'https://www.ebay.com/itm/garmin7',
        ]);
    });

    test('يرفض طلب التحليل الذكي بدون مصادقة برمز 401', function () {
        $this->postJson("/api/v1/ai/products/{$this->product->id}/analyze", [])
            ->assertUnauthorized();
    });

    test('يحفظ سجل التحليل الذكي للمستخدم المصادق في قاعدة البيانات بنجاح', function () {
        $response = $this->actingAs($this->user, 'sanctum')
            ->postJson("/api/v1/ai/products/{$this->product->id}/analyze", [
                'purchase_price' => 380.00,
                'selling_price' => 599.99,
                'shipping_cost' => 20.00,
            ]);

        $response->assertOk()
            ->assertJsonPath('success', true);

        expect(AIAnalysis::count())->toBe(1);

        $analysis = AIAnalysis::first();
        expect($analysis->user_id)->toBe($this->user->id)
            ->and($analysis->canonical_product_id)->toBe($this->product->id);
    });

    test('ينفذ التحليل دون حفظ في قاعدة البيانات عند تمرير save=false', function () {
        $this->actingAs($this->user, 'sanctum')
            ->postJson("/api/v1/ai/products/{$this->product->id}/analyze", [
                'purchase_price' => 380.00,
                'selling_price' => 599.99,
                'save' => false,
            ])
            ->assertOk()
            ->assertJsonPath('success', true);

        expect(AIAnalysis::count())->toBe(0);
    });

    test('يعيد 404 للمنتج غير الموجود و422 للمدخلات المالية غير الصالحة', function () {
        $this->actingAs($this->user, 'sanctum')
            ->postJson('/api/v1/ai/products/999999/analyze', [
                'purchase_price' => 100,
            ])
            ->assertNotFound()
            ->assertJsonPath('success', false);

        $this->actingAs($this->user, 'sanctum')
            ->postJson("/api/v1/ai/products/{$this->product->id}/analyze", [
                'purchase_price' => -50,
            ])
            ->assertUnprocessable();
    });

    test('يفرض قرار AVOID تلقائياً عبر الـ API عندما يكون المنتج خاسراً', function () {
        $response = $this->actingAs($this->user, 'sanctum')
            ->postJson("/api/v1/ai/products/{$this->product->id}/analyze", [
                'purchase_price' => 700.00,
                'selling_price' => 500.00,
                'shipping_cost' => 25.00,
            ]);

        $response->assertOk()
            ->assertJsonPath('success', true);

        expect($response->getContent())->toContain('AVOID');
    });

    test('يسمح لصاحب التحليل بعرض سجلّه ويمنع أي مستخدم آخر (حماية من ثغرة IDOR)', function () {
        // 1. المستخدم الأول ينشئ تحليلاً
        $this->actingAs($this->user, 'sanctum')
            ->postJson("/api/v1/ai/products/{$this->product->id}/analyze", [
                'purchase_price' => 380.00,
                'selling_price' => 599.99,
            ])
            ->assertOk();

        $analysis = AIAnalysis::firstOrFail();

        // 2. صاحب التحليل يستطيع استرجاعه بنجاح (200)
        $this->actingAs($this->user, 'sanctum')
            ->getJson("/api/v1/ai/analyses/{$analysis->id}")
            ->assertOk()
            ->assertJsonPath('success', true);

        // 3. مستخدم آخر يحاول الوصول لنفس السجل -> مرفوض (403)
        $otherUser = User::factory()->create();

        $this->actingAs($otherUser, 'sanctum')
            ->getJson("/api/v1/ai/analyses/{$analysis->id}")
            ->assertForbidden();
    });

})->group('evaluation', 'feature-3');