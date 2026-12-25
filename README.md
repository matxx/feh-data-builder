# feh-skill-effects

Typed, executable model of the effects of Fire Emblem Heroes skills, parsed from the official English descriptions
and checked against the skill records of [feh-assets-json](https://github.com/matxx/feh-assets-json).

It feeds the short skill descriptions of feh-peeler and the combat engine feh-battle-simulator.

See [docs/design.md](docs/design.md) for the model. The Claude skill `.claude/skills/grammar` continues the parser
work, one batch at a time.

## Usage

Ruby 3.4.1, then `bundle install`. The skills and messages are read from a feh-assets-json checkout: `FEH_ASSETS_JSON`
if set, else `feh-assets-json` next to this repo.

- `bin/export`: writes `out/skill-effects.min.json` (the effects alone, without repetitions, for a browser) and
  `out/skill-effects.json`, one entry per skill with a description (`effects`, `simplified`,
  `check`).
- `bin/coverage [count] [prefix]`: sentences and skills fully understood, then the most frequent unknown parts.
- `bundle exec rspec`, `bundle exec rubocop`.
