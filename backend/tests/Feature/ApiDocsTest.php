<?php

namespace Tests\Feature;

use App\Models\Admin;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class ApiDocsTest extends TestCase
{
    use RefreshDatabase;

    public function test_api_docs_are_for_the_admin_only_on_the_live_server(): void
    {
        $this->app['env'] = 'production';

        $this->get('/docs/api')->assertForbidden();

        $this->actingAs(Admin::factory()->create(), 'admin');
        $this->get('/docs/api')->assertOk();
        $this->get('/docs/api.json')->assertOk()->assertJsonPath('paths./v1/sync.post.operationId', fn ($id) => $id !== null);
    }
}
