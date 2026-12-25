<?php

use App\Exceptions\AI\AISchemaValidationException;
use App\Services\AI\Validation\AIResponseValidator;

describe('الوحدة 5: مدقق استجابات الذكاء الاصطناعي وصمام الأمان (AIResponseValidator)', function () {

    beforeEach(function () {
        $this->validator = new AIResponseValidator();

        // استجابة ذكاء اصطناعي سليمة كقاعدة للاختبارات
        $this->baseResponse = [
            'recommendation' => [
                'decision' => 'BUY',
                'confidence' => 0.88,
                'summary' => 'منتج واعد بهامش ربح جيد.',
            ],
            'opportunity' => ['score' => 80, 'level' => 'HIGH'],
            'profitability' => ['profit' => '40.0000', 'margin' => '40.00%', 'assessment' => 'ربحية ممتازة'],
            'competition' => ['level' => 'MEDIUM', 'score' => 45],
            'risk' => ['level' => 'LOW', 'score' => 20, 'factors' => ['منافسة متوسطة']],
            'reasons' => ['طلب قوي في السوق'],
            'warnings' => [],
            'action_plan' => ['ابدأ بدفعة تجريبية صغيرة'],
        ];

        // سياق بيانات حتمي سليم محسوب من Laravel
        $this->baseContext = [
            'financial_analysis' => [
                'is_profitable' => ['value' => true],
                'estimated_profit' => ['value' => '40.0000'],
                'profit_margin_percent' => ['value' => '40.00%'],
                'purchase_price' => ['value' => 50.0],
                'selling_price' => ['value' => 100.0],
                'shipping_cost' => ['value' => 10.0, 'is_verified' => true],
            ],
            'market' => ['offers_count' => 5],
            'deterministic_heuristics' => [
                'opportunity_score' => ['value' => 82.5],
                'risk_score' => ['value' => 18.0],
            ],
        ];
    });

    test('يمرر الاستجابة السليمة ويفرض أرقام Laravel الحتمية بدقة', function () {
        $result = $this->validator->validate($this->baseResponse, $this->baseContext);

        expect($result['recommendation']['decision'])->toBe('BUY')
            ->and($result['profitability']['profit'])->toBe('40.0000')
            ->and($result['profitability']['margin'])->toBe(40.0)
            ->and($result['opportunity']['score'])->toBe(82.5)
            ->and($result['opportunity']['level'])->toBe('HIGH')
            ->and($result['risk']['score'])->toBe(18.0)
            ->and($result['risk']['level'])->toBe('LOW');
    });

    test('يرفض الاستجابة عند نقص قسم أساسي أو وجود قرار غير مسموح ويطلق استثناء', function () {
        $missingSection = $this->baseResponse;
        unset($missingSection['action_plan']);

        expect(fn () => $this->validator->validate($missingSection, $this->baseContext))
            ->toThrow(AISchemaValidationException::class, 'Missing or invalid top-level section: [action_plan]');

        $invalidDecision = $this->baseResponse;
        $invalidDecision['recommendation']['decision'] = 'MAYBE';

        expect(fn () => $this->validator->validate($invalidDecision, $this->baseContext))
            ->toThrow(AISchemaValidationException::class, 'recommendation.decision must be one of');
    });

    test('ينقض توصية BUY ويحولها إلى AVOID عند الخسارة ويمسح أرقام الربح المختلقة', function () {
        $context = $this->baseContext;
        $context['financial_analysis']['is_profitable']['value'] = false;
        $context['financial_analysis']['estimated_profit']['value'] = '-15.0000';
        $context['financial_analysis']['profit_margin_percent']['value'] = '-15.00%';

        $response = $this->baseResponse;
        $response['profitability']['profit'] = '999.0000'; // رقم وهمي من الـ AI

        $result = $this->validator->validate($response, $context);

        expect($result['recommendation']['decision'])->toBe('AVOID')
            ->and($result['profitability']['profit'])->toBe('-15.0000')
            ->and($result['profitability']['margin'])->toBe(-15.0)
            ->and($result['warnings'])->not->toBeEmpty();
    });

    test('يحول BUY إلى INSUFFICIENT_DATA ويخفض الثقة إلى 0.35 عند غياب عروض السوق', function () {
        $context = $this->baseContext;
        $context['market']['offers_count'] = 0;

        $result = $this->validator->validate($this->baseResponse, $context);

        expect($result['recommendation']['decision'])->toBe('INSUFFICIENT_DATA')
            ->and($result['recommendation']['confidence'])->toBe(0.35);
    });

    test('يخفض توصية BUY إلى WATCH عندما يتجاوز مؤشر المخاطر 60', function () {
        $context = $this->baseContext;
        $context['deterministic_heuristics']['risk_score']['value'] = 75.0;

        $result = $this->validator->validate($this->baseResponse, $context);

        expect($result['recommendation']['decision'])->toBe('WATCH')
            ->and($result['risk']['score'])->toBe(75.0)
            ->and($result['risk']['level'])->toBe('HIGH');
    });

    test('يخفض سقف الثقة إلى 0.75 ويوسم الربحية كتقديرية عند عدم توثيق تكلفة الشحن', function () {
        $context = $this->baseContext;
        $context['financial_analysis']['shipping_cost']['is_verified'] = false;

        $response = $this->baseResponse;
        $response['recommendation']['confidence'] = 0.92;

        $result = $this->validator->validate($response, $context);

        expect($result['recommendation']['confidence'])->toBe(0.75)
            ->and($result['profitability']['assessment'])->toStartWith('[ESTIMATED]');
    });

})->group('evaluation', 'unit-5');