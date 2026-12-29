---
name: parse-new-skills
description: Teach the skill description parser of feh-data-builder the phrases of the new FEH skills it does not understand yet. Use after a game update with new heroes or skills, or when the user asks to continue the parser, its grammar or the skill effects coverage.
---

# Parse the new skills

A new skill written with known phrases is understood without any work. A new phrase is not: it stays as text, shown as
is in the short description, and feh-battle-simulator does not execute the skill. A game update can bring a few.

Goal: every skill fully understood (every clause typed, see `docs/design.md`). Work in small batches and commit each one.

## Before starting

- Read `docs/design.md`: node types and fields must follow its tables. Add a type to the tables when a new one is
  needed.
- Ask the user the current usage limit if unknown; stop on a committed state before it runs out.
- feh-assets-json must be checked out next to this repo, on its running book branch (`book<N>-ongoing`), up to date.

## Loop

1. **Coverage.** Run `bin/coverage --recent=12` (only the skills of the 12 most recent heroes, about one update), then
   `bin/coverage` (all the skills): sentences and skills fully understood, passive stats matching the records, then
   the most frequent unknown parts per kind (condition, effect, target, variable). Write down the numbers.
   An unknown note is not listed: a sentence is understood without its notes.
2. **Pick** the most frequent unknown parts (count first), a handful of the same kind.
3. **Read their context**: the full sentences and skills using them, and the record fields of these skills.
4. **Extend** the grammar (`conditions.rb`, `effects.rb`, `targets.rb`, `vocabulary.rb`), the renderer and `check.rb`
   when the record holds the number. Never map text to a loose type: follow the design tables.
5. **Spec** each new phrase in `spec/` with a real sentence of the game.
6. **Check**: `bundle exec rspec` and `bundle exec rubocop` pass, coverage did not drop for any kind, the
   passive stats printed by `bin/coverage` all match the records, and the renderer output of the skills
   already understood did not change unless intended.
7. **Commit** as the repo's local identity (`matxx`), message: what is understood now and the new numbers.
   Before committing, grep the staged diff for local paths and personal details: none may be committed.
8. Report the numbers to the user, then go back to 1 until nothing is unknown.

## Rules

- The simulator (feh-battle-simulator) reads `formula`, never `expr`: a new amount needs a formula node, documented in
  `docs/design.md`. Run its tests too after changing the output.
- The official English text is the source; fandom texts may differ and are never used.
- Keep unknown parts as text: never guess an effect.
- Values the record holds must be checked against it; a mismatch is a parser bug until proven otherwise.
- No push unless the user asks.
