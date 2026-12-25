<?php

use App\Services\Analysis\LandedCostService;

describe('الوحدة 1: خدمة حساب التكلفة والربح (LandedCostService)', function () {

    beforeEach(function () {
        $this->service = new LandedCostService();
    });

    it('يحسب التكلفة الإجمالية وصافي الربح وهامش الربح بدقة باستخدام القيم الافتراضية', function () {
        // شراء: 100 | شحن: 20 | بيع: 200 | رسوم منصة: 10 | جمارك افتراضية 5% | ضريبة افتراضية 15%
        // الجمارك = 100 * 0.05 = 5.0000
        // وعاء الضريبة = 100 + 20 + 5 = 125.0000  --> الضريبة = 125 * 0.15 = 18.7500
        // التكلفة الواصلة = 125 + 18.75 = 143.7500 --> التكلفة الكلية = 143.75 + 10 = 153.7500
        // صافي الربح = 200 - 153.75 = 46.2500
        $result = $this->service->compute(
            buyPrice: 100,
            shippingCost: 20,
            sellingPrice: 200,
            platformFee: 10,
        );

        expect($result)
            ->toBeArray()
            ->and($result['customs_fee'])->toBe('5.0000')
            ->and($result['vat_amount'])->toBe('18.7500')
            ->and($result['landed_cost'])->toBe('143.7500')
            ->and($result['total_cost'])->toBe('153.7500')
            ->and($result['true_net_profit'])->toBe('46.2500')
            ->and($result['true_margin_percentage'])->toBe('23.1250')
            ->and($result['is_profitable'])->toBeTrue();
    });

    it('يكتشف حالة الخسارة عندما يكون سعر البيع أقل من التكلفة الكلية', function () {
        $result = $this->service->compute(
            buyPrice: 100,
            shippingCost: 20,
            sellingPrice: 120,
        );

        expect($result['true_net_profit'])->toBe('-23.7500')
            ->and($result['is_profitable'])->toBeFalse();
    });

    it('لا يختلق ربحاً أو هامشاً عندما يكون سعر البيع غير موجود', function () {
        $result = $this->service->compute(
            buyPrice: 100,
            shippingCost: 0,
            sellingPrice: null,
        );

        expect($result['landed_cost'])->toBe('120.7500')
            ->and($result['selling_price'])->toBeNull()
            ->and($result['true_net_profit'])->toBeNull()
            ->and($result['true_margin_percentage'])->toBeNull()
            ->and($result['is_profitable'])->toBeNull();
    });

    it('يحول نسب الجمارك والضريبة المدخلة كأرقام صحيحة إلى نسب عشرية تلقائياً', function () {
        $result = $this->service->compute(
            buyPrice: 100,
            shippingCost: 20,
            sellingPrice: 200,
            customsRate: 10,
            vatRate: 20,
        );

        expect($result['customs_rate'])->toBe('0.1000')
            ->and($result['vat_rate'])->toBe('0.2000')
            ->and($result['landed_cost'])->toBe('156.0000')
            ->and($result['true_net_profit'])->toBe('44.0000');
    });

})->group('evaluation', 'unit-1');