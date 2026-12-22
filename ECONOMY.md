# Economy and progression

The game starts in play. Pause opens the menu. Heroes and Upgrades apply on the next run; Settings apply on resume. Records shows achievements, daily progress, lifetime statistics and unlocked themes. Themes unlock automatically at floors 1, 4, …, 28, derived from the highest floor **entered**. A death counts even if later revived.

## Initial balance

All amounts are integer coins in `progression/economy.gd`. Score and combo do not multiply currency. Each regular pickup gives 1, optional bonus 3, ordinary clear 2 and boss clear 10 instead of 2. Pickups bank immediately. Clearing the first floor pays starting bonuses once, preventing restart farming.

| Purchase | Sequential costs | Effect |
| --- | --- | --- |
| Jump power | 25 / 60 / 120 | +3 px/s per level |
| Air control | 20 / 45 / 90 | +2 percentage points per level |
| Coin magnet | 30 / 60 / 120 | +6 px per level |
| Starting bonus | 40 / 90 / 150 | +1 coin per level on first clear |
| One-time shield | 160 | Survive one hazard or fall every run |
| Astronaut / Wizard | 120 / 240 | Unlock and select; four other heroes free |

With five pickups per floor, no optional pickups and no ads, the first ten clears yield 86 run coins (50 pickups, eight ordinary clears and two bosses), plus 45 for first clear, five perfect clears and first boss, plus 25 for the daily challenge. The 156 total covers Astronaut or multiple early upgrades, not both premium heroes. Later ten-floor blocks yield 86 before bonuses. Reaching floor 100 pays 100 once. Daily goals cycle through 3, 4 and 5 cumulative clears at UTC midnight, auto-paying once. This is a starting model, not measured retention. Offline time uses the device clock; rollback does not reopen an earlier day.

## Persistence and integration

`progression/progress.gd` owns transactions. A version-1 JSON snapshot at `user://progress.json` is written to a sibling file and renamed after flush. The previous validated snapshot is retained as `.bak`. Invalid structure, version, balances, selections or levels trigger backup recovery, then defaults. Write failures leave progress in memory and show a warning in MENU. Run position is not saved. Physics tuning never initializes progression.

Game-over space below y=250 is available for optional buttons in `game.ui` (place below the menu in sibling order). Capture `game.progress.data.stats.runs` at request time. Only after successful completion call `game.revive(run_id)` or `game.progress.grant_ad_reward(kind, run_id)` followed by `game.update_results()`. Kinds: `daily` (+20 once per UTC day), `double` (repeat run coins once, not daily or achievement rewards, closes revive), `shield` (next run, nonstacking). Revive returns to the current entry with score, consumed pickups and currency intact. All return false for stale or ineligible requests.

Run `godot --headless --fixed-fps 60 -s tests/progress_test.gd` to exercise the model, disk recovery, menus, rewards, milestones and gameplay integration with a separate test save.
