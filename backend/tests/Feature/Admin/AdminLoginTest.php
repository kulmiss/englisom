<?php

namespace Tests\Feature\Admin;

use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class AdminLoginTest extends TestCase
{
    use RefreshDatabase;

    public function test_guests_are_sent_to_the_login_page(): void
    {
        $this->get('/admin')->assertRedirect('/admin/login');
        $this->get('/admin/login')->assertOk()->assertSee('EngliSom');
    }

    public function test_a_learner_cannot_open_the_admin_panel(): void
    {
        $this->actingAs(User::factory()->create(), 'web');

        $this->get('/admin')->assertRedirect('/admin/login');
    }

    public function test_the_create_admin_command_works(): void
    {
        $this->artisan('englisom:admin')
            ->expectsQuestion('Admin email', 'boss@example.com')
            ->expectsQuestion('Name', 'Boss')
            ->expectsQuestion('Password (at least 10 characters)', 'very-secret-1')
            ->assertSuccessful();

        $this->assertDatabaseHas('admins', ['email' => 'boss@example.com']);
    }
}
