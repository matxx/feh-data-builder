# frozen_string_literal: true

module FehSkillEffects
  module Description
    # One effect of a list: `grants Atk/Spd+5 to unit`, `unit deals +5 damage`...
    module Effects
      include Vocabulary

      # fixed phrases, compared after lowercasing their first letter
      PHRASES = {
        "neutralizes effects that guarantee foe's follow-up attacks and effects that prevent unit's follow-up attacks" =>
          { 'type' => 'neutralize', 'what' => 'follow_up_blockers' },
        "neutralizes effects that guarantee foe's follow-up attacks and prevent unit's follow-up attacks" =>
          { 'type' => 'neutralize', 'what' => 'follow_up_blockers' },
        "neutralizes effects that prevent unit's follow-up attacks" => { 'type' => 'neutralize',
                                                                         'what' => 'unit_follow_up_prevention', },
        "neutralizes effects that guarantee unit's and foe's follow-up attacks" => { 'type' => 'neutralize',
                                                                                     'what' => 'follow_up_guarantees', },
        "neutralizes effects that guarantee foe's follow-up attacks" => { 'type' => 'neutralize',
                                                                          'what' => 'foe_follow_up_guarantee', },
        'neutralizes effects that inflict "Special cooldown charge -X" on unit' =>
          { 'type' => 'neutralize', 'what' => 'unit_special_charge_penalty' },
        'neutralizes effects that grant "Special cooldown charge +X" to foe or inflict "Special cooldown charge -X" on unit' =>
          { 'type' => 'neutralize', 'what' => 'special_charge_effects' },
        'warp movement granted by this skill is not affected by movement-obstruction effects from skills' => { 'type' => 'warp_unobstructed' },
        "neutralizes 【Panic】 and any penalties to unit's Atk/Res that take effect on unit at this time" =>
          { 'type' => 'neutralize', 'what' => 'new_penalties', 'who' => 'unit', 'stats' => %w[atk res], 'statuses' => ['Panic'] },
        "calculates damage using the lower of foe's Def or Res" => { 'type' => 'lower_def_res' },
        'unit attacks twice' => { 'type' => 'attacks_twice', 'who' => 'unit' },
        "neutralizes effects that allow foe to make a follow-up attack before unit's next attack" =>
          { 'type' => 'neutralize', 'what' => 'foe_desperation' },
        "foe can make a follow-up attack before unit's next attack" => { 'type' => 'foe_desperation' },
        'neutralizes effects that boost values along with weapon-triangle advantage or reduce values along with ' \
        'weapon-triangle disadvantage (Triangle Adept) on unit and foe' => { 'type' => 'neutralize', 'what' => 'triangle_adept' },
        "calculates damage using the lower of foe's Def or Res when Special triggers" =>
          { 'type' => 'lower_def_res', 'timing' => 'special_triggers' },
        'any "reduces damage by X%" effect that can be triggered only once per combat by unit\'s equipped Special skill can be ' \
        'triggered up to twice per combat' => { 'type' => 'special_reduction_uses', 'times' => 2 },
        'raises a triggered Potent Follow to 100%' => { 'type' => 'full_potent_follow' },
        'converts stat penalties into bonuses' => { 'type' => 'penalties_to_bonuses', 'target' => { 'who' => 'unit' } },
        'unit can counterattack regardless of foe\'s range' => { 'type' => 'counter_any_range' },
        'unit makes a guaranteed follow-up attack' => { 'type' => 'follow_up', 'who' => 'unit' },
        'foe cannot make a follow-up attack' => { 'type' => 'prevent_follow_up', 'who' => 'foe' },
        'unit cannot make a follow-up attack' => { 'type' => 'prevent_follow_up', 'who' => 'unit' },
        'foe cannot counterattack' => { 'type' => 'prevent_counter', 'who' => 'foe' },
        'unit cannot counterattack' => { 'type' => 'prevent_counter', 'who' => 'unit' },
        'unit transforms' => { 'type' => 'transform' },
        'removes the condition to transform' => { 'type' => 'always_transform' },
        'foe cannot recover HP during or after combat' => { 'type' => 'prevent_heal', 'who' => 'foe' },
        "neutralizes foe's \"reduces damage by X%\" effects from non-Special skills" =>
          { 'type' => 'neutralize', 'what' => 'foe_non_special_damage_reduction' },
        'disables foe\'s skills that "calculate damage using the lower of foe\'s Def or Res"' => { 'type' => 'disable_lower_def_res' },
        "foe can counterattack before unit's first attack" => { 'type' => 'foe_vantage' },
        "calculates damage using foe's Res" => { 'type' => 'target_res' },
        'unit can move to a space adjacent to that ally' => { 'type' => 'warp', 'within' => 1, 'of' => 'that_ally' },
        'inflicts status on those foes preventing counterattacks' => { 'type' => 'prevent_counter', 'who' => 'those_foes' },
        'calculates each stat penalty independently' => { 'type' => 'stat_penalty_independent' },
        "skill effect's Range is determined by unit's weapon's Range" => { 'type' => 'range_from_weapon' },
        "reduces damage from foe's first attack to a maximum of 1" => { 'type' => 'damage_cap', 'value' => 1, 'on' => 'first' },
        'neutralizes the "unit can move 1 extra space" effect of this skill' => { 'type' => 'neutralize_extra_movement' },
        'unit cannot be slowed by terrain' => { 'type' => 'ignore_terrain' },
        "neutralizes \"reduces damage by X%\" effects from unit's non-Special skills" =>
          { 'type' => 'neutralize', 'what' => 'unit_non_special_damage_reduction' },
        'neutralizes foe\'s non-Special "if foe would reduce unit\'s HP to 0, unit survives with 1 HP" effects' =>
          { 'type' => 'neutralize', 'what' => 'foe_non_special_miracle' },
        'neutralizes the "converts bonuses on target into penalties" effect' => { 'type' => 'neutralize', 'what' => 'panic' },
        "disables all ally skills (excluding unit's)" => { 'type' => 'disable_ally_skills' },
        'disables all ally skills' => { 'type' => 'disable_ally_skills' },
        # the words of the status itself, which lasts until the next action of the unit
        "disables all ally skills (excluding unit's) during combat through unit's next action" => { 'type' => 'disable_ally_skills' },
        'neutralizes "effective against" bonuses for all movement types' =>
          { 'type' => 'neutralize', 'what' => 'effective', 'against' => %w[infantry armored cavalry flying] },
        'neutralizes stat penalties' => { 'type' => 'neutralize', 'what' => 'stat_penalties', 'who' => 'unit' },
        'unit can move to a space within 2 spaces of any ally that has entered combat during the current turn' =>
          { 'type' => 'warp', 'within' => 2, 'entered_combat' => true },
        'neutralizes effects that grant "Special cooldown charge +X" to foe' => { 'type' => 'neutralize', 'what' => 'foe_special_charge_bonus' },
        'neutralizes effects that grant "Special cooldown charge +X" to foe or inflict "Special cooldown charge -X" on unit or ally' =>
          { 'type' => 'neutralize', 'what' => 'special_charge_effects' },
        'disables foe\'s effects that "calculate damage using the lower of foe\'s Def or Res"' => { 'type' => 'disable_lower_def_res' },
        'grants "effective against all weapon types" to unit' => { 'type' => 'effective', 'against' => ['all weapons'] },
        'foe cannot trigger Specials' => { 'type' => 'prevent_special', 'who' => 'foe' },
        'unit and target ally swap spaces' => { 'type' => 'swap' },
        "unit's Special cooldown count does not go down" => { 'type' => 'cooldown_frozen', 'who' => 'unit' },
        'neutralizes any Bonus effects active on that foe' => { 'type' => 'neutralize', 'what' => 'bonus_effects', 'who' => 'foe' },
        'enables Canto' => { 'type' => 'keyword', 'keyword' => 'Canto' },
        're-enables Canto' => { 'type' => 're_enable_canto' },
        'neutralizes penalties' => { 'type' => 'neutralize', 'what' => 'penalties', 'who' => 'unit' },
        'neutralizes "reduces damage by X%" effects from non-Special skills' =>
          { 'type' => 'neutralize', 'what' => 'foe_non_special_damage_reduction' },
        'neutralizes "reduces damage by X%" effects from foe\'s non-Special skills' =>
          { 'type' => 'neutralize', 'what' => 'foe_non_special_damage_reduction' },
        "neutralizes effects that guarantee foe's follow-up attacks and effects that prevent unit's or ally's follow-up attacks" =>
          { 'type' => 'neutralize', 'what' => 'follow_up_blockers' },
        'unit survives with 1 HP' => { 'type' => 'survive' },
        'disables skills of all foes, excluding foe in combat' => { 'type' => 'disable_foe_skills_outside_combat' },
        'disables skills of all foes excluding foe in combat' => { 'type' => 'disable_foe_skills_outside_combat' },
        "disables unit's and foe's skills that change attack priority" => { 'type' => 'disable_priority_change' },
        'grants "unit can move 1 extra space" to unit' => { 'type' => 'extra_movement', 'value' => 1,
                                                            'target' => { 'who' => 'unit' }, },
        'if Canto has already been triggered, re-enables Canto' => { 'type' => 're_enable_canto' },
        'unit can make a follow-up attack before foe can counterattack' => { 'type' => 'desperation' },
        'foe\'s attack triggers unit\'s Special' => { 'type' => 'special_on_defense' },
        "neutralizes foe's \"reduces damage by X%\" effects from foe's non-Special skills" =>
          { 'type' => 'neutralize', 'what' => 'foe_non_special_damage_reduction' },
        'unit can counterattack before foe\'s first attack' => { 'type' => 'vantage' },
        'unit can make a follow-up attack before foe\'s next attack' => { 'type' => 'desperation' },
        'foe suffers a guaranteed follow-up attack' => { 'type' => 'follow_up', 'who' => 'unit' },
        'neutralizes any Penalty on unit' => { 'type' => 'neutralize', 'what' => 'penalty_effects', 'who' => 'unit' },
        "reduces damage from foe's follow-up attack to a maximum of 1" =>
          { 'type' => 'damage_cap', 'value' => 1, 'on' => 'follow_up' },
        "neutralizes effects that guarantee foe's follow-up attacks and effects that prevent unit or ally's follow-up attacks" =>
          { 'type' => 'neutralize', 'what' => 'follow_up_blockers' },
        "foe's attacks deal +10 damage" => { 'type' => 'damage_taken', 'value' => 10, 'who' => 'unit' },
        'foes cannot move through spaces adjacent to unit' => { 'type' => 'obstruct', 'who' => 'foes', 'within' => 1 },
        "unit's HP cannot be healed" => { 'type' => 'prevent_heal', 'who' => 'unit' },
        "neutralizes effects that prevent ally's counterattacks" => { 'type' => 'neutralize',
                                                                      'what' => 'ally_counter_prevention', },
        'neutralizes effects that inflict "Special cooldown charge -X" on unit or ally' =>
          { 'type' => 'neutralize', 'what' => 'special_charge_penalty', 'who' => 'unit_or_ally' },
        'neutralizes bonuses (from skills like Fortify, Rally, etc.) on foe' =>
          { 'type' => 'neutralize', 'what' => 'bonuses', 'who' => 'foe' },
        "calculates their damage using the lower of foe's Def or Res" => { 'type' => 'lower_def_res' },
        "reduces damage from foe's attacks to a maximum of 1" => { 'type' => 'damage_cap', 'value' => 1 },
        "neutralizes effects that prevent unit's counterattacks" => { 'type' => 'neutralize',
                                                                      'what' => 'unit_counter_prevention', },
        'unit can move through foes\' spaces' => { 'type' => 'pass' },
        'skill effect\'s Range is treated as 1' => { 'type' => 'range_treated_as', 'range' => 1 },
        # the definitions of Divine Veins
        'foe cannot warp from this space or into this space' => { 'type' => 'prevent_warp', 'within' => 0, 'from' => true },
        'foes treat space as impassable terrain while status is active, but status is destructible' =>
          { 'type' => 'impassable', 'who' => 'foes', 'destructible' => true },
        'allies can move into and occupy space' => { 'type' => 'allies_can_enter' },
        'calculates each stat bonus independently' => { 'type' => 'stat_bonus_independent' },
        "if unit's HP > 1 and foe would reduce unit's HP to 0, unit survives with 1 HP" => { 'type' => 'miracle' },
        "foe can counterattack regardless of unit's range, or foe's Range is the same as the distance between unit and foe" =>
          { 'type' => 'foe_can_counter' },
        **Savior::EFFECTS,
        **AfterCombat::EFFECTS,
      }.transform_keys { |key| key.sub(/\A./, &:downcase) }.freeze

      STAT_CHANGE = /\A(?<stats>#{STATS})(?<sign>[+-])(?<amount>#{AMOUNT})\z/o
      # the ` to ` and ` on ` of a quoted effect are not the ones of the grant
      UNQUOTED = '(?:"[^"]*"|[^"])+?'
      # `a space adjacent to`, `any space within 2 spaces of`
      SPACE = '(?:a|any) space (?:(?<adjacent>adjacent to)|within (?<within>\d+) spaces of)'
      GRAMMAR = [
        *Statuses::EFFECTS,
        *OnMap::EFFECTS,
        *Raids::EFFECTS, *Remainders::EFFECTS, *Refines::EFFECTS,
        *Synonyms::EFFECT_GRAMMAR,
        *Equivalents::EFFECT_GRAMMAR,
        *Paraphrases::EFFECT_GRAMMAR,
        *Expressions::EFFECT_GRAMMAR,
        *Idioms::EFFECT_GRAMMAR,
        *Restatements::EFFECT_GRAMMAR,
        *Rewordings::EFFECT_GRAMMAR,
        *Variants::EFFECT_GRAMMAR,
        *Uniques::EFFECTS,
        *Dragonflowers::EFFECTS,
        *Partners::EFFECTS,
        *Engage::EFFECTS,
        *Duo::EFFECTS,
        *Styles::EFFECTS,
        *Cadenza::EFFECTS,
        [/\Adisables skills of all (?<color>red|blue|green|colorless) foes, excluding foe in combat\z/i,
         ->(m) { { 'type' => 'disable_foe_skills_outside_combat', 'color' => m[:color] } },],
        [/\Acalculates damage using (?<n>\d+)% of unit's (?<stat>Atk|Spd|Def|Res) instead of the value of unit's Atk\z/i,
         ->(m) { { 'type' => 'attack_with', 'stat' => Vocabulary.stats(m[:stat]).first, 'percent' => m[:n].to_i } },],
        [/\Aneutralizes ?(?<status>【(?!Bonus|Penalty)[^】]+】) ?on (?<target>.+)\z/i,
         ->(m) { { 'type' => 'remove_status', 'status' => Vocabulary.keyword(m[:status]), 'target' => Targets.parse(m[:target]) } },],
        [/\Aneutralizes effects of ?(?<status>#{KEYWORD})\z/io,
         ->(m) { { 'type' => 'neutralize', 'what' => 'status', 'status' => Vocabulary.keyword(m[:status]), 'who' => 'unit' } },],
        [/\Aunit can move to #{SPACE} (?:any|an?) (?:(?<moves>#{TargetNames::MOVES}) )?ally(?: within (?<ally>\d+) spaces(?: of unit)?)?\z/io,
         ->(m) { { 'type' => 'warp', 'within' => spaces(m), 'ally_within' => m[:ally]&.to_i, 'move' => TargetNames.move_types(m[:moves]) }.compact },],
        [/\AActs as difficult terrain for foes(?: with Range = (?<range>\d))?\z/i,
         ->(m) { { 'type' => 'difficult_terrain', 'who' => 'foes', 'within' => 0, 'range' => m[:range]&.to_i }.compact },],
        [/\AWhen destroyed, it changes to ?#{Veins::NAME}\z/o, ->(m) { { 'type' => 'becomes_vein', 'vein' => m[:vein] } }],
        [/\AIf any allies occupy spaces with Divine Vein \([A-Z][a-z]+\) applied, attacks targeting those spaces will hit the ally over destroying the Divine Vein\z/,
         ->(_) { { 'type' => 'ally_hit_first' } },],
        [/\AUnit can move to a space within (?<n>\d) spaces where a Divine Vein effect is applied\z/i,
         ->(m) { { 'type' => 'warp', 'within' => m[:n].to_i, 'of' => 'unit', 'vein' => true } },],
        [/\Afoe suffers \+(?<n>#{AMOUNT}) damage from attacks\z/io, ->(m) { { 'type' => 'damage_taken', 'who' => 'foe', 'value' => Vocabulary.amount(m[:n]) } }],
        [/\Acalculates damage from (?<who>unit|foe)'s attacks at (?<n>\d+)%\z/i,
         ->(m) { { 'type' => 'damage_scale', 'who' => m[:who], 'percent' => m[:n].to_i } },],
        [/\Arestores (?<n>\d+)% of unit's max(?:imum)? HP(?: to unit)? as (?:unit's|their) combat begins\z/i,
         ->(m) { { 'type' => 'precombat_heal', 'value' => Values.max_hp_share(m[:n].to_i, 'unit') } },],
        [/\Arestores X HP to unit up to (?<n>\d+)% as unit's combat begins\z/i,
         ->(m) { { 'type' => 'precombat_heal', 'value' => 'X', 'max_percent' => m[:n].to_i } },],
        [/\Arestores (?<expr>[XYZ] × \d+) HP(?: to unit)?\z/i,
         ->(m) { { 'type' => 'heal', 'value' => Values.parse(m[:expr]), 'target' => { 'who' => 'unit' } } },],
        [/\A(?:(?<moves>#{TargetNames::MOVES}) )?allies within (?<ally>\d+) spaces(?: of unit)? can move to #{SPACE} unit(?<free> without being affected by movement-obstruction effects from skills)?\z/io,
         lambda { |m|
           { 'type' => 'guidance', 'within' => spaces(m), 'ally_within' => m[:ally].to_i, 'unobstructed' => m[:free] && true,
             'move' => TargetNames.move_types(m[:moves]), }.compact
         },],
        [/\Aunit can move to a space within (?<n>\d+) spaces of unit\z/i, ->(m) { { 'type' => 'warp', 'within' => m[:n].to_i, 'of' => 'unit' } }],
        [/\Aneutralizes (?<stats>stat penalties and )?(?<n>one|two|three|any) ?【?Penalty】?(?: effects?)?(?: on (?<who>unit))?\z/i,
         lambda { |m|
           { 'type' => 'neutralize', 'what' => 'penalty_effects', 'who' => 'unit',
             'count' => { 'one' => 1, 'two' => 2, 'three' => 3 }[m[:n].downcase], 'stat_penalties' => m[:stats] && true, }.compact
         },],
        [/\Areduces the effect of ?(?<keyword>#{KEYWORD}) ?(?:on unit )?by (?<n>\d+)%\z/io,
         ->(m) { { 'type' => 'reduce_status_effect', 'status' => Vocabulary.keyword(m[:keyword]), 'percent' => m[:n].to_i } },],
        [/\Aunit's next attack deals damage (?:=|equal to) total damage reduced(?<first> from foe's first attack)?\z/i,
         ->(m) { { 'type' => 'reflect_damage', 'strikes' => m[:first] ? 'first' : 'all' } },],
        [/\Aunit's next attack deals damage = (?<n>\d+)% of foe's (?<first>first-)?attack damage prior to reductions\z/i,
         ->(m) { { 'type' => 'reflect_damage', 'strikes' => m[:first] ? 'first' : 'all', 'percent' => m[:n].to_i } },],
        [/\A(?<verb>grants) (?<a>#{STATS}\+\d+) and an additional (?<b>#{STATS}\+[XYZ]) to (?<target>unit)\z/io,
         ->(m) { { 'type' => 'grant', 'items' => [item(m[:a]), item(m[:b])], 'target' => Targets.parse(m[:target]) } },],
        [/\Agrants (?<stats>#{STATS})\+(?<n>\d+)\+X to unit\z/io,
         ->(m) { { 'type' => 'grant', 'items' => [item("#{m[:stats]}+#{m[:n]}"), item("#{m[:stats]}+X")], 'target' => { 'who' => 'unit' } } },],
        [/\Aunit can move to the nearest spaces (?:adjacent to|that are (?<n>two|\d) spaces away from) a foe within (?<within>\d+) spaces\z/i,
         lambda { |m|
           { 'type' => 'warp_to_foe', 'at' => { nil => 1, 'two' => 2 }.fetch(m[:n]) { m[:n].to_i }, 'foe_within' => m[:within].to_i }
         },],
        [/\A(?<verb>boosts|reduces) (?:(?<who>unit|foe)'s )?(?<stats>#{STATS}) by (?<n>\d+)%\z/io,
         lambda { |m|
           { 'type' => 'stat_percent', 'who' => m[:who], 'stats' => Vocabulary.stats(m[:stats]),
             'percent' => m[:verb].casecmp?('boosts') ? m[:n].to_i : -m[:n].to_i, }.compact
         },],
        [/\Aboosts unit's (?<stats>#{STATS}) by (?<expr>number of .+)\z/io,
         lambda { |m|
           { 'type' => 'grant', 'items' => [{ 'stats' => Vocabulary.stats(m[:stats]), 'value' => Values.parse(m[:expr]) }],
             'target' => { 'who' => 'unit' }, }
         },],
        [/\AAccelerates Special trigger \(cooldown count-(?<n>\d+)\)\z/i,
         ->(m) { { 'type' => 'special_cooldown', 'value' => -m[:n].to_i } },],
        [/\ASlows Special trigger \(cooldown count\+(?<n>\d+)\)\z/i,
         ->(m) { { 'type' => 'special_cooldown', 'value' => m[:n].to_i } },],
        [/\A(?:grants )?Special cooldown charge \+(?<n>#{AMOUNT}) to (?<target>.+?) per attack\z/io,
         lambda { |m|
           { 'type' => 'special_charge', 'value' => Vocabulary.amount(m[:n]), 'per' => 'attack',
             'target' => Targets.parse(m[:target]), }
         },],
        [/\Ainflicts Special cooldown charge -(?<n>#{AMOUNT}) on (?<target>.+?) per attack\z/io,
         lambda { |m|
           { 'type' => 'special_charge', 'value' => -Vocabulary.amount(m[:n]), 'per' => 'attack',
             'target' => Targets.parse(m[:target]), 'negative' => m[:n].match?(/[XYZ]/) || nil, }.compact
         },],
        [/\AEffective against (?<classes>.+?) foes\z/i,
         ->(m) { { 'type' => 'effective', 'against' => Conditions.list(m[:classes]) } },],
        [/\AGrants (?<stats>#{STATS})\+(?<n>\d+)\z/o,
         ->(m) { { 'type' => 'stats', 'stats' => Vocabulary.stats(m[:stats]), 'value' => m[:n].to_i } },],
        [/\A(?<verb>grants|inflicts) (?:an )?(?:additional |further )?(?<kind>bonus|penalty) (?:to|on) (?:(?<target>.+?)'s )?(?<stats>#{STATS})(?<during> during combat)? = (?<expr>.+)\z/io,
         ->(m) { formula_change(m) },],
        [/\A(?<who>unit )?deals \+(?<n>#{AMOUNT}) damage(?<per> per attack)?\z/io,
         ->(m) { { 'type' => 'damage', 'value' => Vocabulary.amount(m[:n]) } },],
        [/\A(?<who>unit )?deals \+(?<n>.+?) damage\z/io, lambda { |m|
          { 'type' => 'damage', 'value' => Values.parse(m[:n]) }
        },],
        [/\A(?:unit )?deals damage = (?<n>\d+)% of (?<who>unit|foe)'s (?<stat>Atk|Spd|Def|Res)\z/io,
         lambda { |m|
           { 'type' => 'damage', 'value' => stat_percent(m) }
         },],
        [/\Areduces damage from (?<source>.+?) by an additional (?<n>#{AMOUNT})\z/io,
         lambda { |m|
           { 'type' => 'damage_reduction', 'value' => Vocabulary.amount(m[:n]), 'from' => m[:source], 'additional' => true }
         },],
        [/\Agrants another action to (?<target>.+)\z/i, lambda { |m|
          { 'type' => 'another_action', 'target' => Targets.parse(m[:target]) }
        },],
        [/\A(?<who>unit|target ally|target|(?:unit and )?(?:adjacent )?#{TargetNames::MOVES} allies(?: within \d+ spaces)?) can move (?<n>\d+) extra spaces?\z/io,
         ->(m) { { 'type' => 'extra_movement', 'value' => m[:n].to_i, 'target' => Targets.parse(m[:who].downcase) } },],
        [/\Aneutralizes (?<who>unit|foe)'s bonuses(?: \((?<stats>#{STATS})\))?\z/io,
         ->(m) { { 'type' => 'neutralize', 'what' => 'bonuses', 'who' => m[:who] } },],
        [/\Aneutralizes (?<who>unit|foe)'s bonuses to (?<stats>#{STATS})\z/io,
         lambda { |m|
           { 'type' => 'neutralize', 'what' => 'bonuses', 'who' => m[:who], 'stats' => Vocabulary.stats(m[:stats]) }
         },],
        [/\Aneutralizes penalties on (?<who>unit|foe)\z/i, lambda { |m|
          { 'type' => 'neutralize', 'what' => 'penalties', 'who' => m[:who] }
        },],
        [/\Aneutralizes penalties to (?:(?<who>unit|foe)'s )?(?<stats>#{STATS})\z/io,
         lambda { |m|
           { 'type' => 'neutralize', 'what' => 'penalties', 'who' => m[:who] || 'unit', 'stats' => Vocabulary.stats(m[:stats]) }
         },],
        [/\Areduces damage from (?<source>.+?) by (?<n>#{AMOUNT})%\z/io,
         ->(m) { { 'type' => 'damage_reduction', 'percent' => Vocabulary.amount(m[:n]), 'from' => m[:source] } },],
        [/\Areduces damage from (?<source>.+?) by (?<n>#{AMOUNT})\z/io,
         ->(m) { { 'type' => 'damage_reduction', 'value' => Vocabulary.amount(m[:n]), 'from' => m[:source] } },],
        [/\Areduces damage from (?<source>.+?) by (?<n>\d+)% of (?<who>unit|foe)'s (?<stat>Atk|Spd|Def|Res)\z/io,
         ->(m) { { 'type' => 'damage_reduction', 'value' => stat_percent(m), 'from' => m[:source] } },],
        [/\Areduces damage from attacks during combat and (?:from )?area-of-effect Specials (?:\(excluding Røkkr area-of-effect Specials\) )?by percentage = difference between stats × (?<n>\d+)(?: \(max \d+%\))?\z/i,
         ->(m) { { 'type' => 'dodge', 'multiplier' => m[:n].to_i } },],
        [/\Areduces damage from (?<source>.+?) by percentage = (?<expr>.+)\z/i,
         ->(m) { { 'type' => 'damage_reduction', 'percent' => Values.parse(m[:expr]), 'from' => m[:source] } },],
        [/\Areduces damage from (?<source>foe's (?:first )?attacks?) by (?!an additional )(?<n>.+)\z/io,
         ->(m) { { 'type' => 'damage_reduction', 'value' => Values.parse(m[:n]), 'from' => m[:source] } },],
        [/\A(?:unit )?deals \+(?<n>#{AMOUNT}) damage when Special triggers\z/io,
         ->(m) { { 'type' => 'special_damage', 'value' => Vocabulary.amount(m[:n]) } },],
        [/\Atreats (?<who>unit|foe)'s (?<stat>Atk|Spd|Def|Res) as if granted \+(?<n>\d+)\z/i,
         lambda { |m|
           { 'type' => 'phantom_stat', 'who' => m[:who], 'stat' => Vocabulary.stats(m[:stat]).first,
             'value' => m[:n].to_i, }
         },],
        [/\Aneutralizes (?<who>unit|foe)'s penalties(?: to (?<stats>#{STATS}))?\z/io,
         lambda { |m|
           { 'type' => 'neutralize', 'what' => 'penalties', 'who' => m[:who],
             'stats' => m[:stats] && Vocabulary.stats(m[:stats]), }.compact
         },],
        [/\Atriggers ?(?<keyword>#{KEYWORD}) ?on (?<target>.+)\z/io,
         lambda { |m|
           { 'type' => 'keyword', 'keyword' => Vocabulary.keyword(m[:keyword]),
             'target' => Targets.parse(m[:target]), }
         },],
        [/\A(?:grants )?Special cooldown charge \+(?<n>#{AMOUNT}) per (?<who>unit|foe)'s attack\z/io,
         lambda { |m|
           # only the attacks of `who`: the charge goes to unit
           { 'type' => 'special_charge', 'value' => Vocabulary.amount(m[:n]), 'per' => "#{m[:who]}_attack",
             'target' => { 'who' => 'unit' }, }
         },],
        [/\ANeutralizes "effective against (?<what>[a-z]+)" bonuses\z/i,
         ->(m) { { 'type' => 'neutralize', 'what' => 'effective', 'against' => [m[:what]] } },],
        [/\A(?<who>Foes|Allies) with Range = (?<range>\d) cannot move through spaces within (?<spaces>\d+) spaces of unit\z/i,
         lambda { |m|
           { 'type' => 'obstruct', 'who' => m[:who].downcase, 'range' => m[:range].to_i, 'within' => m[:spaces].to_i }
         },],
        [/\Areduces the percentage of foe's non-Special "reduce damage by X%" skills by (?<n>\d+)%\z/i,
         ->(m) { { 'type' => 'pierce_damage_reduction', 'percent' => m[:n].to_i } },],
        [/\A(?<verb>grants|inflicts) Special cooldown count ?(?<sign>[+-]) ?(?<n>#{AMOUNT})(?: (?:to|on) (?<target>.+?))?(?: before (?<before>each of (?:unit's|unit's or ally's) (?:follow-up )?attacks|[^,]+?'s first attack(?: and before .+?'s first follow-up attack)?|[^,]+?'s first follow-up attack|foe's second strike|Special triggers before combat))?\z/io,
         ->(m) { cooldown_count(m) },],
        [/\A(?:grants )?Special cooldown charge \+(?<n>#{AMOUNT}) per attack\z/io,
         lambda { |m|
           { 'type' => 'special_charge', 'value' => Vocabulary.amount(m[:n]), 'per' => 'attack',
             'target' => { 'who' => 'unit' }, }
         },],
        [/\Afoes with Range = (?<range>\d) cannot warp into spaces within (?<n>\d+) spaces of unit\z/i,
         ->(m) { { 'type' => 'prevent_warp', 'range' => m[:range].to_i, 'within' => m[:n].to_i } },],
        [/\Afoes cannot warp into spaces within (?<n>\d+) spaces of unit\z/i, ->(m) { { 'type' => 'prevent_warp', 'within' => m[:n].to_i } }],
        [/\AUnit can attack foes within (?<n>\d+) spaces of unit and (?<rows>\d+) rows or \d+ columns centered on unit regardless of unit's range\z/i,
         ->(m) { { 'type' => 'attack_area', 'within' => m[:n].to_i, 'rows' => m[:rows].to_i } },],
        [/\ASpaces (?<area>diagonally adjacent to unit|within \d+ spaces of unit) act as difficult terrain for foes\z/i,
         ->(m) { { 'type' => 'difficult_terrain', 'who' => 'foes', **difficult_area(m[:area]) } },],
        [/\ADeals damage to unit as combat begins = (?<expr>.+)\z/i,
         ->(m) { { 'type' => 'self_damage', 'value' => Values.parse(m[:expr]) } },],
        [/\AUnit can attack foes (?<n>\d) spaces away\z/i, lambda { |m|
          { 'type' => 'attack_range', 'range' => m[:n].to_i }
        },],
        [/\Ainflicts weapon-triangle disadvantage on (?<color>[a-z]+) foes\z/i,
         ->(m) { { 'type' => 'triangle_disadvantage', 'color' => m[:color] } },],
        [/\AUnit deals \+(?<n>\d+) damage when area-of-effect Special triggers\z/i,
         ->(m) { { 'type' => 'damage', 'value' => m[:n].to_i, 'on' => 'area_special' } },],
        [/\Adeals damage to foe = (?<expr>.+?)(?: as combat begins)?\z/i,
         ->(m) { { 'type' => 'precombat_damage', 'value' => Values.parse(m[:expr]), 'target' => { 'who' => 'foe' } } },],
        [/\Areduces the percentage of foe's non-Special "reduce damage by X%" skills by percentage = (?<expr>.+)\z/i,
         ->(m) { { 'type' => 'pierce_damage_reduction', 'percent' => Values.parse(m[:expr]) } },],
        [/\Adestroys enemy army's Divine Vein ice effects \(such as Ice or Icicle\) applied on spaces within (?<n>\d+) rows or \d+ columns centered on unit\z/i,
         ->(m) { { 'type' => 'destroy_ice', 'rows' => m[:n].to_i } },],
        [/\AUnit can move to a space within (?<n>\d+) spaces of any ally within (?<ally>\d+) spaces that has entered combat or used an Assist skill during the current turn\z/i,
         ->(m) { { 'type' => 'warp', 'within' => m[:n].to_i, 'ally_within' => m[:ally].to_i, 'after' => %w[combat assist] } },],
        [/\AUnit and allies within (?<n>\d+) rows or \d+ columns centered on unit cannot be inflicted with (?<status>#{KEYWORD})\z/io,
         lambda { |m|
           { 'type' => 'immune', 'statuses' => [Vocabulary.keyword(m[:status])],
             'target' => { 'who' => 'allies', 'include' => 'unit', 'rows' => m[:n].to_i, 'columns' => m[:n].to_i }, }
         },],
        [/\Agrants an additional \+(?<n>\d+), up to (?<max>\d+), to each bonus on (?<target>.+)\z/i,
         ->(m) { { 'type' => 'additional_bonus', 'value' => m[:n].to_i, 'max' => m[:max].to_i, 'target' => Targets.parse(m[:target]) } },],
        [/\Aunit's Potent Follow deals damage = (?<expr>.+)\z/i,
         ->(m) { { 'type' => 'damage', 'value' => Values.parse(m[:expr]), 'on' => 'potent_follow' } },],
        [/\A(?:unit )?deals damage = (?<n>\d+)% of difference between stats\z/i,
         ->(m) { { 'type' => 'damage', 'value' => { 'percent' => m[:n].to_i, 'of' => 'stat_difference', 'formula' => { 'percent' => m[:n].to_i, 'term' => { 'difference' => 'compared' } } } } },],
        [/\A(?<who>foe|unit) suffers \+(?<n>#{AMOUNT}) damage\z/io, ->(m) { { 'type' => 'damage_taken', 'who' => m[:who], 'value' => Vocabulary.amount(m[:n]) } }],
        [/\AGrants weapon-triangle advantage against (?<color>[a-z]+) foes\z/i, ->(m) { { 'type' => 'triangle_advantage', 'color' => m[:color] } }],
        [/\Adeals (?<n>\d+) damage to (?<target>unit|foe)(?<begins> as combat begins)?\z/i,
         ->(m) { { 'type' => m[:begins] ? 'precombat_damage' : 'fixed_damage', 'value' => m[:n].to_i, 'target' => Targets.parse(m[:target]) } },],
        [/\ASkill effect's Range is treated as (?<n>\d)\z/i, ->(m) { { 'type' => 'range_treated_as', 'range' => m[:n].to_i } }],
        [/\Arestores (?<n>#{AMOUNT}) HP\z/io, ->(m) { { 'type' => 'heal', 'value' => Vocabulary.amount(m[:n]), 'target' => { 'who' => 'unit' } } }],
        # the words of Specials; the `(unit's Atk minus foe's Def or Res)` of an area-of-effect Special is read
        # as a note before the effect
        [%r{\ATreats foe's Def/Res as if reduced by (?<n>\d+)%(?: when Special triggers)?\z}i,
         ->(m) { { 'type' => 'special_defense_percent', 'percent' => m[:n].to_i } },],
        [/\AUnit deals additional damage = total (?<what>bonuses on unit|penalties on foe)\z/i,
         ->(m) { { 'type' => 'damage', 'value' => Values.parse("total #{m[:what]}") } },],
        [/\ADoubles damage dealt\z/i, ->(_) { { 'type' => 'special_damage_percent', 'percent' => 100 } }],
        [/\ADisables non-Special skills that "reduce damage by X%\.?"\z/i,
         ->(_) { { 'type' => 'neutralize', 'what' => 'foe_non_special_damage_reduction', 'timing' => 'special_triggers' } },],
        [/\ABoosts damage (?:dealt )?by (?<n>\d+)%\z/i, ->(m) { { 'type' => 'special_damage_percent', 'percent' => m[:n].to_i } }],
        [/\ARestores HP = (?<n>\d+)% of damage dealt\z/i, ->(m) { { 'type' => 'special_drain', 'percent' => m[:n].to_i } }],
        [/\A(?:before combat this unit initiates, )?foes in an? (?:area near|wide area around) target take damage equal to(?: (?<times>[\d.]+) [×x])?(?: \(unit's Atk (?:minus|-) foe's Def or Res\))?\z/i,
         ->(m) { { 'type' => 'special_aoe', 'percent' => ((m[:times] || '1').to_f * 100).round } },],
        # `Boosts damage by 40% of unit's Spd`: written in Specials, and after `when Special triggers`
        [/\Aboosts (?:Special )?damage by (?<expr>.+)\z/i,
         ->(m) { { 'type' => 'damage', 'value' => Values.parse(m[:expr]), 'timing' => 'special_triggers' } },],
        [/\Areduces the percentage of foe's non-Special "reduces? damage by X%" skills by (?<n>\d+)%\z/i,
         ->(m) { { 'type' => 'pierce_damage_reduction', 'percent' => m[:n].to_i } },],
        [/\A(?<who>foes) with Range = (?<range>\d) cannot move through spaces adjacent to unit\z/i,
         ->(m) { { 'type' => 'obstruct', 'who' => 'foes', 'range' => m[:range].to_i, 'within' => 1 } },],
        [/\Ainflicts "restricts movement to 1 space" on (?<target>.+)\z/i, ->(m) { { 'type' => 'gravity', 'target' => Targets.parse(m[:target]) } }],
        [/\A(?<change>De|In)creases (?:the )?Spd difference necessary for (?<who>unit or ally|unit|ally|foe|combat target) to make a follow-up attack by (?<n>#{AMOUNT})\z/io,
         lambda { |m|
           { 'type' => 'follow_up_threshold', 'who' => m[:who].tr(' ', '_'), **signed(m[:change].casecmp?('de') ? '-' : '+', m[:n]) }
         },],
        [/\AIncreases (?:the )?Spd difference necessary for (?<who>unit|foe) to make a follow-up attack by (?<expr>.+)\z/i,
         ->(m) { { 'type' => 'follow_up_threshold', 'who' => m[:who], 'value' => Values.parse(m[:expr]) } },],
        [/\Agrants an additional \+(?<n>\d+) to each corresponding stat for (?<target>.+)\z/i,
         ->(m) { { 'type' => 'additional_bonus', 'value' => m[:n].to_i, 'target' => Targets.parse(m[:target]) } },],
        [/\A(?:unit )?deals (?<n>\d+) damage to (?<target>.+)\z/i, ->(m) { { 'type' => 'fixed_damage', 'value' => m[:n].to_i, 'target' => Targets.parse(m[:target]) } }],
        [/\A(?:grants )?Special cooldown charge \+(?<n>#{AMOUNT}) to (?<target>unit|foe)\z/io,
         # the game writes `per attack` once for the whole list (`grants ... +1 to unit and inflicts ... -1 on foe per attack`)
         lambda { |m|
           { 'type' => 'special_charge', 'value' => Vocabulary.amount(m[:n]), 'per' => 'attack',
             'target' => Targets.parse(m[:target]), }
         },],
        [/\AEnables ?(?<keyword>#{KEYWORD}) ?during turns (?<from>\d+) through (?<to>\d+)\z/io,
         ->(m) { { 'type' => 'keyword', 'keyword' => Vocabulary.keyword(m[:keyword]), 'turns' => [m[:from].to_i, m[:to].to_i] } },],
        [/\Aenables unit to use ?(?<keyword>#{KEYWORD}) ?on ally\z/io, ->(m) { { 'type' => 'keyword', 'keyword' => Vocabulary.keyword(m[:keyword]) } }],
        [/\Arestores (?<n>\d+)% of (?<who>unit|target)'s maximum HP\z/i, ->(m) { { 'type' => 'heal', 'value' => Values.max_hp_share(m[:n].to_i, m[:who]), 'target' => Targets.parse(m[:who]) } }],
        [/\A(?:unit )?deals damage(?: during combat)? = (?<expr>.+?)(?<special> when Special triggers)?\z/i,
         ->(m) { { 'type' => m[:special] ? 'special_damage' : 'damage', 'value' => Values.parse(m[:expr]) } },],
        [/\Areduces damage from (?<source>.+?) by (?<additional>an additional )?(?<expr>.+)\z/i,
         ->(m) { { 'type' => 'damage_reduction', 'value' => Values.parse(m[:expr]), 'from' => m[:source], 'additional' => !m[:additional].nil? } },],
        [/\AEffect: ?(?<keyword>#{KEYWORD})\z/io, lambda { |m|
          { 'type' => 'keyword', 'keyword' => Vocabulary.keyword(m[:keyword]) }
        },],
        [/\Agrants (?<stats>#{STATS}) ?【Great Talent】 ?\+(?<n>\d+) to (?<target>.+)\z/o, lambda { |m|
          { 'type' => 'great_talent', 'stats' => Vocabulary.stats(m[:stats]), 'value' => m[:n].to_i,
            'target' => Targets.parse(m[:target]), }
        },],
        [/\A(?<verb>grants|inflicts) an additional (?<items>#{UNQUOTED}) (?:to|on) (?<target>.+)\z/io, lambda { |m|
          grant(m)&.merge('additional' => true)
        },],
        [/\A(?<verb>grants|inflicts) (?<items>#{UNQUOTED})(?: |(?<=】))(?:to|on) (?<target>.+)\z/io, ->(m) { grant(m) }],
        [/\A(?<verb>grants|inflicts) (?<items>.+?)\z/io, ->(m) { grant(m, implicit: true) }],
        [/\Aunit makes a guaranteed follow-up attack\z/i, ->(_) { { 'type' => 'follow_up', 'who' => 'unit' } }],
        [/\Afoe cannot make a follow-up attack\z/i, ->(_) { { 'type' => 'prevent_follow_up', 'who' => 'foe' } }],
        [/\Aunit cannot make a follow-up attack\z/i, ->(_) { { 'type' => 'prevent_follow_up', 'who' => 'unit' } }],
        [/\A(?:enables|triggers|grants|unit can use) ?(?<keyword>#{KEYWORD})\z/io,
         ->(m) { { 'type' => 'keyword', 'keyword' => Vocabulary.keyword(m[:keyword]) } },],
        [/\Arestores (?<n>#{AMOUNT}) HP to (?<target>.+)\z/io,
         ->(m) { { 'type' => 'heal', 'value' => Vocabulary.amount(m[:n]), 'target' => Targets.parse(m[:target]) } },],
        [/\Aunit can counterattack regardless of foe's range\z/i, ->(_) { { 'type' => 'counter_any_range' } }],
      ].freeze

      module_function

      def parse(text)
        node = parse_effect(text)
        node = Members.retry(text, node) { |own| parse_effect(own) }
        case node['type']
        when 'damage_reduction' then node.merge(Sources.parse(node['from']))
        when 'keyword' then potent_follow(node)
        else node
        end
      end

      def difficult_area(text)
        text.start_with?('diagonally') ? { 'diagonal' => true } : { 'within' => text[/\d+/].to_i }
      end

      def spaces(match)
        match[:adjacent] ? 1 : match[:within].to_i
      end

      # `triggers【Potent Follow X%】`: the percentage is a value
      def potent_follow(node)
        match = /\APotent Follow (?<n>#{AMOUNT})%\z/o.match(node['keyword'])
        match ? node.merge('type' => 'potent_follow', 'percent' => Vocabulary.amount(match[:n])) : node
      end

      def parse_effect(text)
        text = spaced(text.strip)
        phrase = PHRASES[text.sub(/\A./, &:downcase)]
        return phrase.dup if phrase

        GRAMMAR.each do |pattern, builder|
          match = pattern.match(text)
          node = builder.call(match) if match
          return node if node
        end
        Assists.parse(text) || { 'type' => 'text', 'text' => text }
      end

      # the game often glues a keyword to the next or previous word (`grants【Gallop】to unit`)
      def spaced(text)
        text.gsub(/(?<=[a-z])【/, ' 【').gsub(/】(?=[a-z])/, '】 ')
      end

      # `grants Atk+5,【Null Follow-Up】, and Deep Wounds to unit`
      def grant(match, implicit: false)
        items = Text.split_top_level(match[:items], /,? and(?= |【) ?|, ?|(?<=") and /).map { |item| item(item) }
        return if items.any?(&:nil?)

        type = match[:verb].casecmp?('grants') ? 'grant' : 'inflict'
        node = { 'type' => type, 'items' => items, 'target' => grant_target(match, type, implicit) }
        # read and removed by `Typing`: a passive's stats are written without a target
        node['implicit'] = true if implicit
        node
      end

      def grant_target(match, type, implicit)
        return Targets.parse(match[:target]) unless implicit

        { 'who' => type == 'grant' ? 'unit' : 'foe' }
      end

      def cooldown_count(match)
        node = { 'type' => 'cooldown_count', **signed(match[:sign], match[:n]) }
        node['target'] = Targets.parse(match[:target]) if match[:target]
        node['before'] = match[:before] if match[:before]
        node
      end

      # `-5` => { 'value' => -5 }, `-X` => { 'value' => 'X', 'negative' => true }
      def signed(sign, text)
        value = Vocabulary.amount(text)
        return { 'value' => value } if sign == '+'

        value.is_a?(Integer) ? { 'value' => -value } : { 'value' => value, 'negative' => true }
      end

      def item(text)
        if (change = STAT_CHANGE.match(text))
          { 'stats' => Vocabulary.stats(change[:stats]), **signed(change[:sign], change[:amount]) }
        elsif text.match?(/\A#{KEYWORD}\z/o)
          { 'status' => Vocabulary.keyword(text) }
        elsif text.match?(/\A[A-Z][a-z]+(?: [A-Z][a-z]+)*\z/)
          { 'status' => text }
        else
          Quoted.parse(text)
        end
      end

      def stat_percent(match)
        Values.stat_share(match[:n].to_i, match[:who], Vocabulary.stats(match[:stat]).first)
      end

      def formula_change(match)
        bonus = match[:kind].downcase == 'bonus'
        node = { 'type' => bonus ? 'grant' : 'inflict',
                 'items' => [{ 'stats' => Vocabulary.stats(match[:stats]), 'value' => Values.parse(match[:expr]) }],
                 'target' => if match[:target]
                               Targets.parse(match[:target])
                             else
                               { 'who' => bonus ? 'unit' : 'foe' }
                             end, }
        match[:during] ? node.merge('scope' => 'combat') : node
      end
    end
  end
end
