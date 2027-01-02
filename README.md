# feh-data-builder

Builds the JSON files of [feh-data](https://github.com/matxx/feh-data) which only need the files of the game, read from
[feh-assets-json](https://github.com/matxx/feh-assets-json):

- **the effects of the skills**: a typed, executable model, parsed from the official English descriptions and checked
  against the skill records. It feeds the short skill descriptions of feh-peeler and the combat engine
  feh-battle-simulator. See [docs/design.md](docs/design.md) for the model. The Claude skill
  `.claude/skills/parse-new-skills` teaches the parser the new phrases of a game update;
- **the maps** of the story, the paralogues, the Tactics Drills, Aether Raids..., with their enemies: see
  [maps.rb](lib/feh_data_builder/maps.rb) and [stages.rb](lib/feh_data_builder/stages.rb);
- **the enemies** and the skills no hero has, which are on these maps: see [enemies.rb](lib/feh_data_builder/enemies.rb);
- **the icons of the statuses**: see [statuses.rb](lib/feh_data_builder/statuses.rb), to complete by hand when the game
  has new statuses;
- **the heroes**, their arts, stats and ranks: see [units.rb](lib/feh_data_builder/units.rb);
- **their skills**, with the descriptions and the owners: see [skills.rb](lib/feh_data_builder/skills.rb);
- **the captain skills** of Summoner Duels, in the same files as the other skills (category `captain`): see
  [captain_skills.rb](lib/feh_data_builder/captain_skills.rb).

What only the websites know (availabilities, ratings, exact release dates...) comes from
[feh-scraper](https://github.com/matxx/feh-scraper), once a day.

## Usage

Ruby 3.4, then `bundle install`. The skills and messages are read from a feh-assets-json checkout: `FEH_ASSETS_JSON`
if set, else `feh-assets-json` next to this repo.

- `bin/export`: writes `out/skill-effects.min.json` (the effects alone, without repetitions, for a browser) and
  `out/skill-effects.json`, one entry per skill with a description (`effects`, `simplified`,
  `check`). Then `out/maps.json`, `out/enemies.json` and `out/statuses.json`. It warns about the statuses
  without an icon.
- `bin/export_units`: writes `out/units.json`, `out/units-arts.json`, `out/units-stats.json`,
  `out/units-stats-ranks.json` and `out/growth-vectors.json` (which levels raise a stat).
- `bin/export_skills`: writes `out/skills.json`, `out/skills-descriptions.json`, `out/skills_units.json` and
  `out/constants.json`. It stops at a name of `db/updates.json` which the game does not
  have, and warns about the descriptions which use a keyword without its definition.
- `bin/coverage [count] [prefix]`: sentences and skills fully understood, then the most frequent unknown parts.
- `bundle exec rspec`, `bundle exec rubocop`.

`db/updates.json` has the date, the refines, the remixes and the new captain skills of each version, which the files of the game
do not tell. The Claude skill `.claude/skills/update-refines-and-remixes` adds a version. feh-scraper reads this file too.
