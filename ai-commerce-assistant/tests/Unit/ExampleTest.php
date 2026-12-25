<?php

namespace Tests\Unit;

use PHPUnit\Framework\TestCase;

class ExampleTest extends TestCase
{
    public function test_addition_is_correct(): void
    {
        $result = 10 + 20;

        $this->assertEquals(30, $result);
    }
}