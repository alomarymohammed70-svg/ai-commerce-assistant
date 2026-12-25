<?php

use App\Services\Matching\ProductMatchingService;

describe('الوحدة 4: استخراج رقم الموديل في خدمة المطابقة (ProductMatchingService)', function () {

    beforeEach(function () {
        $this->matcher = new ProductMatchingService();
    });

    test('يستخرج أرقام الموديلات بدقة من عناوين المنتجات المتنوعة', function (
        string $title,
        string $expectedModel
    ) {
        $model = $this->matcher->extractModelNumber($title);

        expect($model)
            ->toBeString()
            ->toBe($expectedModel);
    })->with([
        'سماعة سوني بشرطة'             => ['Sony WH-1000XM4 Wireless Headphones', 'WH-1000XM4'],
        'شاحن أبل بأحرف صغيرة'         => ['Apple MacBook Charger a1289 Original', 'A1289'],
        'هاتف سامسونج بموديل قصير'     => ['Samsung Galaxy S24 Ultra 256GB', 'S24'],
        'سماعة بوز بدون شرطة'          => ['Bose QC45 Bluetooth Headphones', 'QC45'],
    ]);

    test('يحول الشرطة السفلية إلى شرطة عادية ويوحد الأحرف إلى كبيرة', function () {
        $model = $this->matcher->extractModelNumber('Logitech mx_3000pro Gaming Mouse');

        expect($model)->toBe('MX-3000PRO');
    });

    test('يعيد أول رقم موديل عند وجود أكثر من موديل في نفس العنوان', function () {
        $model = $this->matcher->extractModelNumber('Replacement Cable for WH-1000XM4 and QC45');

        expect($model)->toBe('WH-1000XM4');
    });

    test('يعيد null عندما لا يحتوي عنوان المنتج على رقم موديل صالح', function (string $title) {
        $model = $this->matcher->extractModelNumber($title);

        expect($model)->toBeNull();
    })->with([
        'عنوان عام بدون أرقام'            => ['Classic Leather Men Wallet Black'],
        'أرقام فقط بدون بادئة حروف'       => ['Wireless Earbuds 2026 Edition'],
        'حرف مع رقم واحد فقط (أقل من الحد)' => ['Gaming Mouse Version X9 Pro'],
    ]);

})->group('evaluation', 'unit-4');