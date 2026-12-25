<?php

use App\Models\CanonicalProduct;
use App\Models\Category;
use App\Models\ProductListing;
use App\Models\ProductSource;
use App\Models\User;
use App\Services\Analysis\LandedCostService;
use Illuminate\Support\Facades\Cache;
use Illuminate\Support\Facades\Hash;
use Illuminate\Support\Facades\Http;

describe('اختبارات إضافية (البند 12): توقعات مخصصة، تزييف HTTP، حماية المعدل، وأمان البيانات', function () {

    beforeEach(function () {
        Cache::flush();
    });

    test('تعمل التوقعات المخصصة في Pest على فحص صحة النظام ودقة الأرقام المالية', function () {
        // 1. استخدام التوقع المخصص toBeApiSuccess على نقطة فحص جاهزية النظام
        $healthResponse = $this->getJson('/api/v1/health');
        expect($healthResponse)->toBeApiSuccess();
        $healthResponse->assertJsonPath('data.status', 'healthy');

        // 2. استخدام التوقع المخصص toBeDecimalMoney على مخرجات BCMath المالية
        $cost = (new LandedCostService())->compute(buyPrice: 100, shippingCost: 20, sellingPrice: 200);
        expect($cost['landed_cost'])->toBeDecimalMoney()
            ->and($cost['true_net_profit'])->toBeDecimalMoney();
    });

    test('يمنع الاتصال الخارجي بـ eBay والكتابة في قاعدة البيانات للمستخدم غير المصادق (Http::fake)', function () {
        Http::fake();

        $this->getJson('/api/v1/market-research/ebay/search?q=wireless+printer&store=true')
            ->assertUnauthorized();

        $this->getJson('/api/v1/market-research/ebay/items/v1%7CEBAY-101%7C0?store=true')
            ->assertUnauthorized();

        // التأكد من عدم إرسال أي طلب شبكة خارجي نهائياً
        Http::assertNothingSent();

        // التأكد من عدم كتابة أي سجلات في قاعدة البيانات
        expect(ProductSource::count())->toBe(0)
            ->and(ProductListing::count())->toBe(0)
            ->and(CanonicalProduct::count())->toBe(0);
    });

    test('يحظر محاولات تسجيل الدخول المتكررة بعد تجاوز الحد المسموح برمز 429 (Rate Limiting)', function () {
        $user = User::factory()->create([
            'email' => 'rate.limit@example.com',
            'password' => Hash::make('CorrectPass123!'),
        ]);

        // إرسال 10 محاولات خاطئة (الحد المسموح في routes/api.php هو throttle:10,1)
        for ($i = 0; $i < 10; $i++) {
            $this->postJson('/api/v1/auth/login', [
                'email' => $user->email,
                'password' => 'WrongPass!',
            ]);
        }

        // المحاولة الـ 11 يجب أن تُرفض بـ 429 حتى لو كانت كلمة المرور صحيحة
        $this->postJson('/api/v1/auth/login', [
            'email' => $user->email,
            'password' => 'CorrectPass123!',
        ])->assertTooManyRequests();
    });

    test('يحجب الحمولة الخام (raw_payload) افتراضياً ولا يكشفها إلا عند الطلب الصريح', function () {
        $category = Category::factory()->create(['name' => 'إلكترونيات']);
        $source = ProductSource::factory()->create(['code' => 'ebay']);

        $product = CanonicalProduct::create([
            'category_id' => $category->id,
            'name' => 'Sony WH-1000XM5 Headphones',
            'slug' => 'sony-wh-1000xm5',
            'brand' => 'Sony',
            'base_currency' => 'USD',
        ]);

        $listing = ProductListing::create([
            'canonical_product_id' => $product->id,
            'source_id' => $source->id,
            'category_id' => $category->id,
            'external_id' => 'v1|SONY-XM5|0',
            'title' => 'Sony WH-1000XM5 Wireless Headphones',
            'price' => 349.99,
            'currency' => 'USD',
            'is_available' => true,
            'raw_payload' => ['internal_secret' => 'SECRET_RAW_PAYLOAD_TOKEN'],
            'url' => 'https://www.ebay.com/itm/sony-xm5',
        ]);

        // الطلب الافتراضي: يجب ألا تظهر البيانات الخام الحساسة
        $defaultResponse = $this->getJson("/api/v1/listings/{$listing->id}");
        expect($defaultResponse)->toBeApiSuccess();
        expect($defaultResponse->getContent())->not->toContain('SECRET_RAW_PAYLOAD_TOKEN');

        // الطلب الصريح مع include_raw=true: يسمح بإرجاع البيانات الخام
        $rawResponse = $this->getJson("/api/v1/listings/{$listing->id}?include_raw=true");
        expect($rawResponse)->toBeApiSuccess();
        expect($rawResponse->getContent())->toContain('SECRET_RAW_PAYLOAD_TOKEN');
    });

})->group('evaluation', 'extra');