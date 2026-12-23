<?php

namespace Tests\Feature\Admin;

use App\Filament\Resources\UiTexts\Pages\ManageUiTexts;
use App\Models\UiText;
use Filament\Actions\CreateAction;
use Livewire\Livewire;

class AppTextsTest extends AdminTestCase
{
    public function test_a_text_is_picked_from_the_app_and_changed(): void
    {
        $this->assertSame('Bilow', UiText::defaults()['start']);

        Livewire::test(ManageUiTexts::class)
            ->callAction(CreateAction::class, ['key' => 'start', 'value_so' => 'Aan bilowno'])
            ->assertHasNoFormErrors();

        $this->getJson('/api/v1/config')->assertOk()->assertJsonPath('texts.start', 'Aan bilowno');
    }

    public function test_a_key_the_app_does_not_know_is_refused(): void
    {
        Livewire::test(ManageUiTexts::class)
            ->callAction(CreateAction::class, ['key' => 'home.start_button', 'value_so' => 'x'])
            ->assertHasFormErrors(['key']);

        $this->assertSame(0, UiText::count());
    }

    public function test_push_texts_use_the_admins_text_first(): void
    {
        $this->assertSame('Toddobaadkaaga', UiText::forServer('push.weekly.title'));
        UiText::create(['key' => 'push.weekly.title', 'value_so' => 'Usbuuca']);
        $this->assertSame('Usbuuca', UiText::forServer('push.weekly.title'));
    }
}
