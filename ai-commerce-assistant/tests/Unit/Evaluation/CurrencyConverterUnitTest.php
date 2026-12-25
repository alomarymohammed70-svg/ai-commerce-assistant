<?php

use App\Services\Currency\StaticCurrencyConverter;

describe('الوحدة 2: محوّل العملات الثابت (StaticCurrencyConverter)', function () {

    beforeEach(function () {
        $this->converter = new StaticCurrencyConverter();
    });

    test('يحول المبالغ بدقة بين العملات المدعومة (باستخدام Datasets)', function (
        string $from,
        string $to,
        float $amount,
        string $expected
    ) {
        $result = $this->converter->convert($amount, $from, $to);

        expect($result)->toBe($expected);
    })->with([
        'دولار إلى ريال سعودي'   => ['USD', 'SAR', 100, '375.0000'],
        'ريال سعودي إلى دولار'   => ['SAR', 'USD', 375, '100.0000'],
        'دولار إلى ريال يمني'    => ['USD', 'YER', 10, '2500.0000'],
        'ريال سعودي إلى يمني'    => ['SAR', 'YER', 3.75, '250.0000'],
        'مسافات وأحرف صغيرة'     => [' usd ', 'sar', 10, '37.5000'],
    ]);

    test('يعيد نفس المبلغ ومعامل 1 عند التحويل لنفس العملة', function () {
        expect($this->converter->convert(50.5, 'EUR', 'EUR'))->toBe('50.5000')
            ->and($this->converter->getRate('EUR', 'EUR'))->toBe('1.000000');
    });

    test('يحسب سعر الصرف بدقة 6 خانات عشرية عبر getRate', function () {
        expect($this->converter->getRate('USD', 'SAR'))->toBe('3.750000')
            ->and($this->converter->getRate('USD', 'YER'))->toBe('250.000000');
    });

    test('يطلق استثناء InvalidArgumentException عند إدخال عملة مصدر غير مدعومة', function () {
        expect(fn () => $this->converter->convert(100, 'XYZ', 'USD'))
            ->toThrow(InvalidArgumentException::class, 'Unsupported source currency [XYZ]');
    });

    test('يطلق استثناء InvalidArgumentException عند إدخال عملة هدف غير مدعومة', function () {
        expect(fn () => $this->converter->convert(100, 'USD', 'BTC'))
            ->toThrow(InvalidArgumentException::class, 'Unsupported target currency [BTC]');
    });

})->group('evaluation', 'unit-2');