# frozen_string_literal: true

module FehSkillEffects
  module Description
    # The wordings of book 4, written like those of the later books. They are read first.
    module Paraphrases
      STATS = Vocabulary::STATS
      ALL_STATS = 'Atk/Spd/Def/Res'
      THREE = '3 rows or 3 columns centered on unit'
      CHARGE = 'Special cooldown charge \+1'
      RALLY = 'a bonus granted by a skill like Rally or Hone'
      RALLY_OR_MOVE = "#{RALLY} and/or 1 extra space of movement granted by a skill like Armor March or Armored Boots is active".freeze
      THOSE_WEAPONS = 'bow, dagger, magic,? or staff'

      # --- moments and conditions
      CONDITIONS = [
        [/\bAt the start of combat, if /, 'At start of combat, if '],
        [/(?<=if )(?=Special is ready, )/, "unit's "],
        [/In combat against an (?<moves>infantry, armored, or cavalry) foe, /, 'If foe is \k<moves>, '],
        [/If foe initiates combat and is armored or uses (?<weapons>[a-z, ]+?), or if (?<hp>unit's HP ≤ \d+%), (?=unit can counterattack before foe's first attack)/,
         'If foe is armored, or if foe uses \k<weapons>, or if \k<hp>, ',],
        [/(?<=, and if )unit also deals damage to foe using a Special/, 'unit deals damage to foe using a Special'],
        [/, and also if foe initiates combat, /, ', and also, if foe initiates combat, '],
        [/#{RALLY_OR_MOVE}(?<who> on foe)?(?=, )/o, ->(m) { "#{m[:who] ? 'foe' : 'unit'} has a stat bonus or extra movement" }],
        [/During unit's first combat in player phase or enemy phase, (?=reduces)/, "If it is unit's first combat initiated by unit or first combat initiated by foe that turn, "],
        [/If the number of flying units on team ≥ (?<n>\d) and unit initiates combat, /,
         "If the skill owner's team has \\k<n> or more flying units and unit initiates combat, ",],
      ].freeze

      # --- the units concerned
      GROUPS = [
        [/Reduces damage from foes' attacks during combat to allies within (?<n>\d) spaces by (?<percent>\d+)% and grants (?<stats>#{STATS}\+\d+) to those allies during combat/o,
         "For allies within \\k<n> spaces of unit, reduces damage from foe's attacks by \\k<percent>% and grants \\k<stats> to ally during combat",],
        [/Reduces damage from foes' attacks during combat to allies within (?<n>\d) spaces by (?<percent>\d+)%/,
         "For allies within \\k<n> spaces of unit, reduces damage from foe's attacks by \\k<percent>% during combat",],
        [/Inflicts (?<stats>#{STATS}-\d+) and (?<charge>Special cooldown charge -1) (?<note>\([^)]*\)) on foes within #{THREE}, and those foes suffer guaranteed follow-up attacks during combat/o,
         "For foes within #{THREE}, inflicts \\k<stats> on foe, inflicts \\k<charge> on foe per attack, and foe suffers a guaranteed follow-up attack during combat \\k<note>",],
        [/At start of odd-numbered turns, if any foe's HP ≤ unit's HP-(?<n>\d) and that foe is not adjacent to another foe, (?<what>inflicts [^.]+?) ?on that foe\./,
         "At start of odd-numbered turns, \\k<what> on foes with HP ≤ unit's HP-\\k<n> who are not adjacent to another foe through their next actions.",],
        [/(?<=At start of even-numbered turns, )(?<if>if any foe's HP ≤ unit's HP-\d and that foe is adjacent to another foe, inflicts [^.]+? ?on that foe)\./,
         '\k<if> through its next action.',],
        [/(?<=, )(?<hurt>deals \d+ damage to (?<who>target and foes within \d spaces of target)), and inflicts status on those foes preventing counterattacks/,
         '\k<hurt> and inflicts status on \k<who> preventing counterattacks',],
        [/If ?【Penalty】 ?is active on any foes within 3 columns centered on unit, (?<inflicts>inflicts #{STATS}-\d+) on those foes during combat/o,
         '\k<inflicts> on foes with 【Penalty】 within 3 columns centered on unit during combat',],
        [/Grants (?<stats>#{STATS}\+\d+) to any ally in a cardinal direction from unit during that ally's combat/o,
         'For allies in cardinal directions of unit, grants \k<stats> to ally during combat',],
        [/Inflicts (?<stats>#{STATS}-\d+) on any foe in a cardinal direction from unit during that foe's combat/o,
         'For foes in cardinal directions of unit, inflicts \k<stats> on foe during combat',],
        [/At start of turn or when Play is used, (?<inflicts>inflicts #{STATS}-\d+) on closest foe within (?<n>\d) spaces of unit through their next action\./o,
         'At start of turn, \k<inflicts> on closest foes within \k<n> spaces of unit through their next actions. ' \
         'If Sing or Dance is used, \k<inflicts> on closest foes within \k<n> spaces of unit through their next actions.',],
        [/(?<=If a Rally Assist skill is used by unit, )target can move 1 extra space\. \(That turn only\. Does not stack\. No effect on cavalry allies with Range = 2\.\)/,
         'grants "unit can move 1 extra space" to target ally other than cavalry with Range = 2. (That turn only. Does not stack.)',],
      ].freeze

      # --- the effects
      EFFECTS = [
        [/grants (?<stats>#{STATS}\+\d+) and (?<charge>#{CHARGE} per unit's attack)(?: to unit)? during combat/o, 'grants \k<stats> to unit and grants \k<charge> during combat'],
        [/grants #{ALL_STATS}\+X to unit during combat \(X = current penalty on each of those stats × 2, \+ (?<n>\d); example:[^)]*\), and the following effects will occur based on unit's HP at start of combat:\s+if unit's HP ≥ (?<a>\d+)%, (?<follow>unit makes a guaranteed follow-up attack); if unit's HP ≥ (?<b>\d+)%, (?<deals>deals \+\d+ damage) during combat as well \(except when dealing damage with area-of-effect Specials\)/o,
         "grants #{ALL_STATS}+\\k<n> to unit and grants bonus to unit's #{ALL_STATS} = current penalty on each of those stats × 2 during combat. " \
         "At start of combat, if unit's HP ≥ \\k<a>%, \\k<follow>. " \
         "At start of combat, if unit's HP ≥ \\k<b>%, \\k<deals> during combat (excluding area-of-effect Specials)",],
        [/(?<=if foe does not have a Special skill, )penalty = (?=7\))/, 'value is treated as '],
        [/= (?<plus>\d) \+ (?<count>number of allies who have already acted)(?<times> × \d)? \(max value of (?<max>\d)\)/,
         ->(m) { "= #{m[:count]}#{m[:times]}, + #{m[:plus]} (max #{m[:max]})" },],
        [/= half of total bonuses on unit/, '= 50% of total bonuses on unit'],
        [/(?<if>If unit is within \d spaces of an ally), (?<stats>grants #{STATS}\+\d+) during combat, and (?<follow>unit makes a guaranteed follow-up attack), but after combat, if unit attacked, (?<hurt>deals \d+ damage to nearest ally)/o,
         '\k<if>, \k<stats> to unit during combat and \k<follow>. \k<if>, and if unit attacked, \k<hurt> after combat',],
        [/(?<=if unit is not adjacent to an ally, )(?<inflicts>inflicts #{STATS}-\d+ on foe during combat), and if foe does not have "effective against dragons," (?<follow>unit makes a guaranteed follow-up attack)/io,
         '\k<inflicts>. If unit is not adjacent to an ally, and if foe is not effective against dragons, \k<follow>',],
        [/If foe has no skills with "effective against dragons," (?=inflicts #{STATS}-\d+ on foe during combat\.)/o, 'If foe is not effective against dragons, '],
        [/(?<=grants )(?<charge>#{CHARGE}) to unit (?=per foe's attack)/o, '\k<charge> '],
        [/(?<if>If foe uses #{THOSE_WEAPONS}), (?<reduces>[^.]+?), and if foe is also colorless, grants weapon-triangle advantage to unit and inflicts weapon-triangle disadvantage on foe/o,
         '\k<if>, \k<reduces>. \k<if>, grants weapon-triangle advantage against colorless foes during combat',],
        [/(?<=if unit's Special is ready, )grants an additional (?<stats>#{STATS}\+\d+)/o, 'grants \k<stats> to unit'],
        [/unit makes a guaranteed follow-up attack before foe can counterattack/, 'unit makes a guaranteed follow-up attack and unit can make a follow-up attack before foe can counterattack'],
        [/grants #{CHARGE} and deals (?<n>\+\d) damage to foe per unit's attack/o, "grants Special cooldown charge +1 per unit's attack and deals \\k<n> damage during combat"],
        [/grants (?<stats>#{STATS}\+\d+) during combat, and also grants bonus to unit's Atk = total bonuses on unit's Def and Res × 1\.5/o,
         "grants \\k<stats> to unit and grants bonus to unit's Atk = 150% of total Def/Res bonuses on unit",],
        [/Unit's #{ALL_STATS} = (?<highest>highest respective stat from among allies within \d spaces) during combat\./o,
         "Grants bonus to unit's #{ALL_STATS} = \\k<highest> - unit's stat values during combat.",],
      ].freeze

      EFFECT_GRAMMAR = [
        [/\Agrants Turn Limit\+(?<n>\d)\z/i, ->(m) { { 'type' => 'turn_limit', 'value' => m[:n].to_i } }],
      ].freeze

      CONDITION_GRAMMAR = [
        [/\A(?<who>unit|foe) has a stat bonus or extra movement\z/,
         lambda { |m|
           { 'any' => [{ 'type' => 'rally_bonus_active', 'who' => m[:who] },
                       { 'type' => 'status_active', 'who' => m[:who], 'status' => 'Mobility increased' },] }
         },],
        [/\Adeployed in Aether Raids offense during (?<season>Light|Dark|Astra|Anima) season\z/,
         ->(m) { { 'type' => 'aether_raids_attack', 'season' => m[:season] } },],
        [/\Afoe is not effective against dragons\z/, ->(_) { { 'type' => 'has_effective', 'who' => 'foe', 'against' => 'dragon', 'negated' => true } }],
        [/\Athe skill owner's team has (?<n>\d) or more flying units and unit initiates combat\z/,
         lambda { |m|
           count = { 'who' => 'allies', 'map' => true, 'move' => 'flying', 'include' => 'unit' }
           { 'all' => [{ 'type' => 'count_compare', 'expr' => 'number of flying units on team', 'formula' => { 'count' => count }, 'op' => '≥', 'value' => m[:n].to_i },
                       { 'type' => 'initiates', 'who' => 'unit' },] }
         },],
      ].freeze

      TARGET_GRAMMAR = [
        [/\Aallies who have already acted\z/, ->(_) { { 'who' => 'allies', 'map' => true, 'acted' => true } }],
        [/\A(?<weapons>(?:(?:sword|lance|axe|bow|dagger|magic|staff|dragon|beast)(?:, or | or |, | )){1,9})allies within (?<n>\d) spaces(?: of unit)?\z/,
         ->(m) { { 'who' => 'allies', 'within' => m[:n].to_i, 'weapons' => m[:weapons].scan(/[a-z]+/) - ['or'] } },],
        [/\Afoes with HP ≤ unit's HP-(?<n>\d) who are not adjacent to another foe\z/,
         ->(m) { { 'who' => 'foes', 'map' => true, 'filter' => { 'stat' => 'hp', 'op' => '≤', 'plus' => -m[:n].to_i }, 'alone' => true } },],
        [/\Afoes with 【Penalty】 within 3 columns centered on unit\z/, ->(_) { { 'who' => 'foes', 'columns' => 3, 'status' => 'Penalty' } }],
      ].freeze

      TABLES = [CONDITIONS, GROUPS, EFFECTS].freeze

      module_function

      def normalize(text)
        TABLES.reduce(text) { |result, table| Phrasings.rewrite(result, table) }
      end
    end
  end
end
