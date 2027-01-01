<?php

namespace Tests\Feature\Admin;

use App\Filament\Resources\ShopItems\Pages\ManageShopItems;
use App\Models\ShopItem;
use App\Models\User;
use Filament\Actions\Testing\TestAction;
use Livewire\Livewire;

class ShopAdminTest extends AdminTestCase
{
    public function test_a_bought_shop_item_cannot_be_deleted(): void
    {
        $bought = ShopItem::create(['key' => 'streak_freeze', 'title_so' => 'Barafeyn', 'price_points' => 200]);
        $new = ShopItem::create(['key' => 'hearts_refill', 'title_so' => 'Wadnaha', 'price_points' => 300]);
        User::factory()->create()->purchases()->create(['shop_item_id' => $bought->id, 'points_spent' => 200]);

        Livewire::test(ManageShopItems::class)
            ->assertActionHidden(TestAction::make('delete')->table($bought))
            ->assertActionVisible(TestAction::make('delete')->table($new));
    }
}
