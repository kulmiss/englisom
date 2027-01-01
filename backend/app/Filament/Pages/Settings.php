<?php

namespace App\Filament\Pages;

use App\Models\Setting;
use BackedEnum;
use Filament\Forms\Components\TagsInput;
use Filament\Forms\Components\TextInput;
use Filament\Forms\Components\Toggle;
use Filament\Notifications\Notification;
use Filament\Pages\Page;
use Filament\Schemas\Components\Section;
use Filament\Schemas\Schema;
use Filament\Support\Icons\Heroicon;
use UnitEnum;

/**
 * One page for all app settings. Defaults are in config/englisom.php.
 */
class Settings extends Page
{
    protected string $view = 'filament.pages.settings';

    protected static string|BackedEnum|null $navigationIcon = Heroicon::OutlinedCog6Tooth;

    protected static string|UnitEnum|null $navigationGroup = 'App';

    protected static ?int $navigationSort = 1;

    /** @var array<string, mixed> */
    public ?array $data = [];

    public function mount(): void
    {
        $this->form->fill(Setting::allValues());
    }

    public function form(Schema $schema): Schema
    {
        return $schema->statePath('data')->components([
            Section::make('Hearts (wadnaha)')->columns(2)->schema([
                TextInput::make('hearts_max')->label('Number of hearts')->integer()->minValue(1)->required(),
                TextInput::make('heart_refill_minutes')->label('Minutes to refill one heart')->integer()->minValue(1)->required(),
            ]),
            Section::make('Lessons and tests')->columns(2)->schema([
                TextInput::make('lesson_question_count')->label('Default lesson length (questions)')->integer()->minValue(3)->required(),
                TextInput::make('unit_test_pass_mark')->label('Default unit test pass mark (%)')->integer()->minValue(1)->maxValue(100)->required(),
            ]),
            Section::make('Points and streak')->columns(2)->schema([
                TextInput::make('points_per_lesson')->integer()->minValue(0)->required(),
                TextInput::make('points_per_correct_answer')->integer()->minValue(0)->required(),
                TextInput::make('points_streak_bonus')->integer()->minValue(0)->required(),
                TextInput::make('retry_points_percent')->label('Points for a retried lesson (%)')->integer()->minValue(0)->maxValue(100)->required(),
                TextInput::make('review_points_percent')->label('Points for review (%)')->integer()->minValue(0)->maxValue(100)->required(),
                TagsInput::make('streak_milestones')->label('Streak milestones (days)')->placeholder('Add a number'),
            ]),
            Section::make('EngliSom Plus')->columns(2)->schema([
                TextInput::make('plus_price_monthly')->label('Monthly price (USD)')->numeric()->minValue(0)->required(),
                TextInput::make('plus_price_yearly')->label('Yearly price (USD)')->numeric()->minValue(0)->required(),
                TagsInput::make('plus_features')->label('What Plus includes')->columnSpanFull()
                    ->helperText('Keys the app understands, for example: unlimited_hearts, premium_content.'),
            ]),
            Section::make('App control')->columns(2)->schema([
                TextInput::make('min_app_version')->label('Minimum app version (force update)')->regex('/^\d+\.\d+\.\d+$/')->required(),
                TextInput::make('whatsapp_number')->label('WhatsApp support number')->tel()->placeholder('+2526...'),
                TextInput::make('support_email')->label('Support email')->email()->helperText('Shown on the website and the privacy policy. Google Play needs a contact there.'),
                Toggle::make('maintenance_mode')->label('Maintenance mode')->helperText('The app shows a "come back soon" screen.'),
            ]),
            Section::make('Feature switches')->columns(3)->schema([
                Toggle::make('features.placement_test')->label('Placement test'),
                Toggle::make('features.shop')->label('Shop'),
                Toggle::make('features.leagues')->label('Weekly leagues'),
                Toggle::make('features.share_card')->label('Streak share card'),
                Toggle::make('features.seasonal_theme')->label('Ramadan / Eid theme'),
            ]),
        ]);
    }

    public function save(): void
    {
        $state = $this->form->getState();
        $state['streak_milestones'] = array_values(array_map('intval', $state['streak_milestones'] ?? []));
        $state['support_email'] = (string) ($state['support_email'] ?? '');
        $state['whatsapp_number'] = (string) ($state['whatsapp_number'] ?? '');
        $state['features'] = array_map('boolval', $state['features'] ?? []);

        Setting::setMany($state);

        Notification::make()->title('Settings saved')->success()->send();
    }
}
