<?php

use App\Filament\Widgets\CommerceStatsOverview;
use App\Filament\Widgets\OpportunityScoreChart;
use App\Models\User;
use Filament\Auth\Pages\Login;
use Illuminate\Support\Facades\Hash;
use Livewire\Livewire;

describe('الميزة 2: لوحة التحكم الإدارية وصلاحيات الوصول (Filament Admin Panel)', function () {

    test('تعرض صفحة تسجيل دخول لوحة التحكم باللغة العربية واتجاه RTL', function () {
        $this->get('/admin/login')
            ->assertOk()
            ->assertSee('dir="rtl"', false)
            ->assertSee('lang="ar"', false)
            ->assertSee('تسجيل الدخول');
    });

    test('تعيد توجيه الضيف غير المصادق عليه إلى صفحة تسجيل الدخول', function () {
        $this->get('/admin')->assertRedirect('/admin/login');
        $this->get('/admin/users')->assertRedirect('/admin/login');
    });

    test('تمنع المستخدم العادي من دخول لوحة التحكم ومواردها برمز 403', function () {
        $regularUser = User::factory()->create();

        expect($regularUser->isAdmin())->toBeFalse()
            ->and($regularUser->role)->toBe(User::ROLE_USER);

        $this->actingAs($regularUser)->get('/admin')->assertForbidden();
        $this->actingAs($regularUser)->get('/admin/users')->assertForbidden();
        $this->actingAs($regularUser)->get('/admin/canonical-products')->assertForbidden();
    });

    test('ترفض تسجيل دخول المستخدم العادي عبر نموذج Filament', function () {
        $regularUser = User::factory()->create([
            'password' => Hash::make('SecretPass123!'),
        ]);

        Livewire::test(Login::class)
            ->fillForm([
                'email' => $regularUser->email,
                'password' => 'SecretPass123!',
            ])
            ->call('authenticate')
            ->assertHasFormErrors(['email']);

        $this->assertGuest();
    });

    test('تسمح للمدير المصرح له بتسجيل الدخول والوصول إلى لوحة التحكم والموارد', function () {
        $admin = User::factory()->admin()->create([
            'password' => Hash::make('AdminSecret123!'),
        ]);

        Livewire::test(Login::class)
            ->fillForm([
                'email' => $admin->email,
                'password' => 'AdminSecret123!',
            ])
            ->call('authenticate')
            ->assertHasNoFormErrors();

        $this->assertAuthenticatedAs($admin);

        $this->actingAs($admin)->get('/admin')->assertOk()->assertSee('AI Commerce');
        $this->actingAs($admin)->get('/admin/canonical-products')->assertOk();
        $this->actingAs($admin)->get('/admin/users')->assertOk();
        $this->actingAs($admin)->get('/admin/a-i-analyses')->assertOk();
    });

    test('تعمل مؤشرات الإحصائيات والرسوم البيانية في لوحة التحكم بنجاح للمدير', function () {
        $admin = User::factory()->admin()->create();

        Livewire::actingAs($admin)
            ->test(CommerceStatsOverview::class)
            ->assertOk();

        Livewire::actingAs($admin)
            ->test(OpportunityScoreChart::class)
            ->assertOk();
    });

})->group('evaluation', 'feature-2');