<?php

use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Testing\TestResponse;
use Tests\TestCase;

pest()->extend(TestCase::class)
    ->use(RefreshDatabase::class)
    ->in('Feature');

expect()->extend('toBeDecimalMoney', function () {
    return $this->toBeString()->toMatch('/^-?\d+\.\d{4}$/');
});

expect()->extend('toBeApiSuccess', function () {
    $response = $this->value;

    expect($response)->toBeInstanceOf(TestResponse::class);

    $response->assertSuccessful()
        ->assertJsonPath('success', true)
        ->assertJsonStructure(['success', 'message', 'data']);

    return $this;
});