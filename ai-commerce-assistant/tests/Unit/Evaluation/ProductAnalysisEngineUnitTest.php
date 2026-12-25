<?php

use App\Services\Analysis\ProductAnalysisEngine;

describe('الوحدة 3: محرك التحليل المالي (ProductAnalysisEngine)', function () {

    beforeEach(function () {
        $this->engine = new ProductAnalysisEngine();
    });

    test('يحسب التكلفة والربح والهامش والعائد ومؤشر الفرص لمنتج رابح بدقة', function () {
        // التكلفة الكلية = 30 + 10 + 5 + 5 = 50 | البيع = 100
        // الربح = 50 | هامش الربح = (50/100)*100 = 50% | العائد ROI = (50/50)*100 = 100%
        $result = $this->engine->calculate([
            'currency' => 'USD',
            'purchase_price' => 30,
            'shipping_cost' => 10,
            'estimated_fees' => 5,
            'other_costs' => 5,
            'selling_price' => 100,
            'rating' => 4.6,
            'reviews_count' => 150,
        ]);

        expect($result['total_cost'])->toBe('50.0000')
            ->and($result['estimated_profit'])->toBe('50.0000')
            ->and($result['profit_margin'])->toBe('50.0000')
            ->and($result['return_on_investment'])->toBe('100.0000')
            ->and($result['is_profitable'])->toBeTrue()
            ->and($result['risk_score'])->toBe('0.00')
            ->and($result['competition_level'])->toBe('medium')
            ->and((float) $result['opportunity_score'])->toBeGreaterThanOrEqual(0.0)->toBeLessThanOrEqual(100.0);
    });

    test('يوحّد العملات المختلفة تلقائياً إلى عملة الحساب المستهدفة قبل حساب الربح', function () {
        // شراء: 375 ريال (= 100 دولار) | شحن: 37.5 ريال (= 10 دولار) | بيع: 200 دولار
        $result = $this->engine->calculate([
            'currency' => 'USD',
            'purchase_price' => 375,
            'purchase_currency' => 'SAR',
            'shipping_cost' => 37.5,
            'shipping_currency' => 'SAR',
            'selling_price' => 200,
            'selling_currency' => 'USD',
        ]);

        expect($result['currency'])->toBe('USD')
            ->and($result['purchase_price'])->toBe('100.0000')
            ->and($result['shipping_cost'])->toBe('10.0000')
            ->and($result['total_cost'])->toBe('110.0000')
            ->and($result['estimated_profit'])->toBe('90.0000')
            ->and($result['profit_margin'])->toBe('45.0000')
            ->and($result['is_profitable'])->toBeTrue();
    });

    test('يتجنب خطأ القسمة على صفر عندما يكون سعر البيع والتكلفة صفراً', function () {
        $result = $this->engine->calculate([
            'purchase_price' => 0,
            'selling_price' => 0,
        ]);

        expect($result['total_cost'])->toBe('0.0000')
            ->and($result['estimated_profit'])->toBe('0.0000')
            ->and($result['profit_margin'])->toBe('0.0000')
            ->and($result['return_on_investment'])->toBe('0.0000')
            ->and($result['is_profitable'])->toBeFalse();
    });

    test('يدمج الجمارك والضريبة في التكلفة الكلية عند تمرير نسب صريحة', function () {
        $result = $this->engine->calculate([
            'purchase_price' => 100,
            'shipping_cost' => 20,
            'selling_price' => 200,
            'customs_rate' => 10,
            'vat_rate' => 20,
        ]);

        expect($result['customs_fee'])->toBe('10.0000')
            ->and($result['vat_amount'])->toBe('26.0000')
            ->and($result['landed_cost'])->toBe('156.0000')
            ->and($result['total_cost'])->toBe('156.0000')
            ->and($result['estimated_profit'])->toBe('44.0000');
    });

    test('يحسب الحد الأقصى للمخاطر (100) لمنتج خاسر بتقييم ومراجعات ضعيفة ورأس مال مرتفع', function () {
        // هامش سالب (+40) + تقييم أقل من 3.5 (+30) + مراجعات أقل من 10 (+20) + شراء أكبر من 100 (+10) = 100
        $result = $this->engine->calculate([
            'purchase_price' => 150,
            'selling_price' => 100,
            'rating' => 3.0,
            'reviews_count' => 5,
        ]);

        expect($result['is_profitable'])->toBeFalse()
            ->and($result['risk_score'])->toBe('100.00')
            ->and($result['competition_level'])->toBe('low');
    });

    test('يصنف مستوى المنافسة بدقة حسب عدد المراجعات', function (int $reviewsCount, string $expectedLevel) {
        $result = $this->engine->calculate([
            'purchase_price' => 50,
            'selling_price' => 100,
            'reviews_count' => $reviewsCount,
        ]);

        expect($result['competition_level'])->toBe($expectedLevel);
    })->with([
        'منافسة منخفضة (أقل من 100)'     => [50, 'low'],
        'منافسة متوسطة (100 إلى 999)'     => [250, 'medium'],
        'منافسة عالية (1000 فأكثر)'       => [1200, 'high'],
    ]);

    test('يرفض تمرير كائن غير صالح إلى دالة calculateAndPersist ويطلق استثناء', function () {
        expect(fn () => $this->engine->calculateAndPersist('invalid-object'))
            ->toThrow(InvalidArgumentException::class, 'Product must be an instance of ProductListing or CanonicalProduct.');
    });

})->group('evaluation', 'unit-3');