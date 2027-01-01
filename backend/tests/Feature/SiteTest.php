<?php

namespace Tests\Feature;

use App\Models\Setting;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class SiteTest extends TestCase
{
    use RefreshDatabase;

    public function test_public_pages_open_and_show_the_contact(): void
    {
        Setting::setMany(['support_email' => 'help@example.com', 'whatsapp_number' => '+252 61 000']);

        foreach (['/', '/privacy', '/terms', '/delete-account'] as $page) {
            $this->get($page)->assertOk()->assertSee('EngliSom');
        }
        $this->get('/privacy')->assertSee('mailto:help@example.com', false)->assertSee('wa.me/25261000', false);
    }
}
