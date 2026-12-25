<?php

use App\Models\User;
use Illuminate\Support\Facades\Hash;

describe('الميزة 1: نظام المصادقة وإدارة التوكن عبر API (Auth + Sanctum)', function () {

    test('يسجل مستخدماً جديداً بنجاح ويحفظه في قاعدة البيانات ويعيد Bearer Token', function () {
        $response = $this->postJson('/api/v1/auth/register', [
            'name' => 'أحمد علي',
            'email' => 'new.user@example.com',
            'password' => 'StrongPass123!',
            'password_confirmation' => 'StrongPass123!',
        ]);

        $response->assertCreated()
            ->assertJsonPath('success', true)
            ->assertJsonPath('data.token_type', 'Bearer')
            ->assertJsonStructure([
                'success',
                'message',
                'data' => [
                    'user' => ['id', 'name', 'email'],
                    'token',
                    'token_type',
                ],
            ]);

        // التأكد من وجود التوكن وعدم تسريب كلمة المرور في الرد
        expect($response->json('data.token'))->toBeString()->not->toBeEmpty()
            ->and($response->json('data.user'))->not->toHaveKey('password');

        // التحقق الفعلي من حفظ المستخدم في قاعدة البيانات
        $this->assertDatabaseHas('users', [
            'name' => 'أحمد علي',
            'email' => 'new.user@example.com',
        ]);
    });

    test('يرفض التسجيل ببيانات ناقصة أو بريد غير صالح ويعيد رمز 422', function () {
        $response = $this->postJson('/api/v1/auth/register', [
            'email' => 'invalid-email',
        ]);

        $response->assertUnprocessable()
            ->assertJsonValidationErrors(['name', 'email', 'password']);
    });

    test('يسجل دخول مستخدم موجود ببيانات صحيحة ويعيد التوكن', function () {
        $user = User::factory()->create([
            'email' => 'trader@example.com',
            'password' => Hash::make('StrongPass123!'),
        ]);

        $response = $this->postJson('/api/v1/auth/login', [
            'email' => $user->email,
            'password' => 'StrongPass123!',
        ]);

        $response->assertOk()
            ->assertJsonPath('success', true)
            ->assertJsonPath('data.user.email', 'trader@example.com')
            ->assertJsonPath('data.token_type', 'Bearer');

        expect($response->json('data.token'))->toBeString()->not->toBeEmpty()
            ->and($response->json('data.user'))->not->toHaveKey('password');
    });

    test('يرفض تسجيل الدخول بكلمة مرور خاطئة', function () {
        $user = User::factory()->create([
            'password' => Hash::make('StrongPass123!'),
        ]);

        $response = $this->postJson('/api/v1/auth/login', [
            'email' => $user->email,
            'password' => 'WrongPassword!',
        ]);

        expect($response->status())->toBeIn([401, 422])
            ->and($response->json('success'))->toBeFalse();
    });

    test('يمنع الضيف غير المصادق (401) ويسمح للمستخدم المصادق بجلب ملفه الشخصي', function () {
        // 1. محاولة بدون مصادقة
        $this->getJson('/api/v1/auth/me')->assertUnauthorized();

        // 2. محاولة كمستخدم مصادق عليه عبر Sanctum
        $user = User::factory()->create();

        $this->actingAs($user, 'sanctum')
            ->getJson('/api/v1/auth/me')
            ->assertOk()
            ->assertJsonPath('success', true)
            ->assertJsonPath('data.email', $user->email);
    });

    test('يسجل الخروج ويلغي صلاحية التوكن بحذفه من قاعدة البيانات', function () {
        $user = User::factory()->create([
            'password' => Hash::make('StrongPass123!'),
        ]);

        // تسجيل الدخول للحصول على توكن حقيقي
        $loginResponse = $this->postJson('/api/v1/auth/login', [
            'email' => $user->email,
            'password' => 'StrongPass123!',
        ]);

        $token = $loginResponse->json('data.token');
        $this->assertDatabaseCount('personal_access_tokens', 1);

        // تسجيل الخروج باستخدام التوكن
        $this->withToken($token)
            ->postJson('/api/v1/auth/logout')
            ->assertOk()
            ->assertJsonPath('success', true);

        // التأكد من حذف التوكن نهائياً من قاعدة البيانات
        $this->assertDatabaseCount('personal_access_tokens', 0);
    });

})->group('evaluation', 'feature-1');