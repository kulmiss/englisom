<?php

namespace App\Filament\Resources\Users\Pages;

use App\Enums\PointReason;
use App\Filament\Resources\Users\UserActions;
use App\Filament\Resources\Users\UserResource;
use App\Models\User;
use App\Services\Hearts;
use App\Services\Streak;
use Filament\Resources\Pages\EditRecord;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Support\Facades\DB;

class EditUser extends EditRecord
{
    protected static string $resource = UserResource::class;

    /** Game numbers a learner can never set from the app, so they are not "fillable". */
    private const GAME_FIELDS = ['points', 'streak_days', 'hearts', 'streak_freezes'];

    protected function getHeaderActions(): array
    {
        return [
            UserActions::grantPlus(),
            UserActions::resetHearts(),
            UserActions::toggleBlock(),
        ];
    }

    /** Show the numbers the learner sees in the app now (hearts come back with time, a missed day ends the streak). */
    protected function mutateFormDataBeforeFill(array $data): array
    {
        $data['hearts'] = Hearts::current($this->record);
        $data['streak_days'] = Streak::current($this->record);

        return $data;
    }

    /**
     * The game numbers are set one by one (a plain update ignored them, so the
     * admin's changes were lost without a word).
     *
     * @param  User  $record
     */
    protected function handleRecordUpdate(Model $record, array $data): Model
    {
        return DB::transaction(function () use ($record, $data) {
            $record = User::lockForUpdate()->findOrFail($record->id);
            $game = array_intersect_key($data, array_flip(self::GAME_FIELDS));
            $record->update(array_diff_key($data, $game));

            $points = isset($game['points']) ? (int) $game['points'] : $record->points;
            if ($points !== $record->points) {
                // Kept in the points history, like every other change.
                $record->pointEvents()->create(['amount' => $points - $record->points, 'reason' => PointReason::AdminAdjust]);
                $record->points = $points;
            }

            // Compared with what the form showed, so saving only a new name changes nothing else.
            $streak = isset($game['streak_days']) ? (int) $game['streak_days'] : Streak::current($record);
            if ($streak !== Streak::current($record)) {
                // As if the learner was active yesterday: the streak shows now,
                // and goes on when they learn today (like a streak repair).
                $record->streak_days = $streak;
                $record->last_streak_date = $streak > 0 ? Streak::today($record)->subDay() : null;
                $record->longest_streak = max($record->longest_streak, $streak);
            }

            if (isset($game['hearts']) && (int) $game['hearts'] !== Hearts::current($record)) {
                $record->hearts = min((int) $game['hearts'], Hearts::max());
                $record->hearts_updated_at = now();
            }

            if (isset($game['streak_freezes'])) {
                $record->streak_freezes = (int) $game['streak_freezes'];
            }

            $record->save();

            return $record;
        });
    }
}
