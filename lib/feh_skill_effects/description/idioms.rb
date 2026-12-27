# frozen_string_literal: true

module FehSkillEffects
  module Description
    # The wordings of book 6, written like those of the later books. They are read first.
    module Idioms
      STATS = Vocabulary::STATS
      KEYWORD = Vocabulary::KEYWORD
      ALL_STATS = 'Atk/Spd/Def/Res'
      THREE = '3 rows or 3 columns centered on unit'
      ANY_THREE = '3 (?:rows or 3 columns|columns or 3 rows) centered on unit'
      NO_STACK = '(?<note>\(Only highest value applied\. Does not stack\.\))'
      ARMED = 'bow, dagger, magic, or staff'

      # --- moments and conditions
      CONDITIONS = [
        [/(?<=, )(?=if (?:≥|=|≤) \d+%?, [^.]+?, and also, if ≥ \d+%, )(?<first>[^.]+?), and also, (?=if ≥ \d+%, )/, '\k<first>; '],
        [/(?<=X = highest total bonuses among unit and allies within 2 spaces of unit\), )and if foe is not armored or cavalry, /, 'and also, if foe is infantry or flying, '],
        [/\bIf (?<kinds>armored or cavalry) foe initiates combat, /, 'If foe initiates combat, and if foe is \k<kinds>, '],
        [/(?<=, )if unit initiates combat and (?=total bonuses on unit \+ total penalties on foe ≥)/, 'if unit initiates combat, and if '],
        [/(?<=, )if unit initiates combat and has (?=weapon-triangle advantage or)/, 'if unit initiates combat, and if unit has '],
        [/(?<=has weapon-triangle advantage or )(?=【Penalty】)/, 'if '],
        [/(?<=, )if unit initiates combat against an? (?<colors>(?:red|blue|green|colorless),[^.,]*,? or [a-z]+) foe, /, 'if unit initiates combat, and if foe is \k<colors>, '],
        [/if (?<own>unit's (?<stat>Atk|Spd|Def|Res)) > (?<foe>foe's \k<stat>) at start of combat, /, 'if \k<own> at start of combat > \k<foe>, '],
        [/if unit's or foe's Special triggered before or during this combat and if unit can attack in combat, /,
         "unit's or foe's Special triggered before or during this combat, and if unit can attack, ",],
        [/triggered before or during combat, unit deals/, 'triggered before or during this combat, unit deals'],
        [/if both unit's and foe's (?<hp>HP ≥ \d+%) and unit initiates combat/, "if unit's \\k<hp> and foe's \\k<hp> and unit initiates combat"],
        [/(?<=can trigger )their Special, the following/, "unit's Special, the following"],
        [/If unit's (?<hp>HP ≥ \d+% at start of combat) and unit attacks, after combat, /, "After combat, if unit's \\k<hp>, and if unit attacked, "],
        [/if unit's (?<hp>HP ≥ \d+% at start of combat), unit's HP > 1, and (?=foe would reduce unit's HP to 0)/, "if unit's \\k<hp>, and if unit's HP > 1 and "],
        [/During unit's first combat in player phase or enemy phase, grants (?<stats>#{STATS}\+\d+) to unit and restores (?<n>\d+) HP to unit after combat/o,
         "If it is unit's first combat initiated by unit or first combat initiated by foe that turn, grants \\k<stats> to unit during combat and restores \\k<n> HP to unit after combat",],
        [/(?<=by )unit or targets unit during turns (?<a>\d) through (?<b>\d), (?<effect>[^.]+)\. \(Once per turn only\.\)/,
         'unit or targets unit, and if it is turns \k<a> through \k<b>, \k<effect> (once per turn).',],
        [/At start of turn 2, turn 4, and all later turns, unit transforms/, 'At start of turn, if it is turn 2 or turn 4 onward, unit transforms'],
        [/At the start of turn (?<n>[2-9]), /, 'At start of turn, if it is turn \k<n>, '],
        [/At the start of turns 1 through 3 or if unit's HP < 100% at start of turn, /, "At start of turn, if it is turns 1 through 3 or unit's HP < 100%, "],
        [/During turns 1-3, or if unit's HP < 100% at start of combat, (?<stats>[^.]+? during combat), and also, if Special triggers (?<note>\([^)]*\)), (?<effects>[^.]+)/,
         "If it is turns 1 through 3 or unit's HP < 100% at start of combat, \\k<stats>. If it is turns 1 through 3 or unit's HP < 100% at start of combat, when Special triggers, \\k<effects> \\k<note>",],
        [/if unit is within (?<n>\d) spaces of 2 or more allies, /, 'if number of allies within \k<n> spaces of unit ≥ 2, '],
        [/(?<=, and also, )if foe in combat is in a cardinal direction of unit, foe cannot counterattack, but otherwise, (?<deals>unit deals [^.]+)\./,
         "if foe is in a cardinal direction of unit, foe cannot counterattack. At start of combat, if unit's HP ≥ 25%, and if foe is not in a cardinal direction of unit, \\k<deals> during combat.",],
        [/if there are X or more foes within #{ANY_THREE}, unit attacks twice\. \(X = 1 when there are ≤ 2 foes on the enemy team, X = 2 when there are 3-5 foes, and X = 3 when there are ≥ 6 foes\.\)/o,
         'if the foes within 3 rows or 3 columns are enough for the enemy team, unit attacks twice during combat.',],
        [/(?<=max 3; if foe's HP ≥ 75% at start of combat), however(?=, value)/, ''],
        [/ (?<unit>grants [^.]+ to unit during combat) on (?<parity>odd|even)-numbered turns\./, ' \k<unit> on \k<parity>-numbered turns.'],
        [/(?<=\A|\. )(?<effects>Grants [^.]+?) during combat on (?<parity>odd|even)-numbered turns\./,
         ->(m) { "If it is an #{m[:parity]}-numbered turn, #{m[:effects].sub('Grants', 'grants')} during combat." },],
      ].freeze

      # --- the units concerned
      GROUPS = [
        [/If ≥ (?<k>\d), grants "when unit deals damage to foe during combat, restores (?<n>\d+) HP to unit (?<note>\([^)]*\))" to unit and allies within (?<within>\d) spaces of unit during combat/,
         ->(m) { m.pre_match.include?('movement types') ? healing_for_all(m) : m[0] },],
        [/a Rally skill or movement Assist skill \((?:[^()])*\) is used by unit or targets unit/, 'a Rally or movement Assist skill is used by unit or targets unit'],
        [/Grants (?<stats>#{STATS}\+\d+) to allies within (?<n>\d) spaces during combat against (?<weapons>#{ARMED}) foes/o,
         'For allies within \k<n> spaces of unit, if foe uses \k<weapons>, grants \k<stats> to ally during combat',],
        [/Grants (?<stats>#{STATS}\+\d+) and the effect "if unit's Atk > foe's Res during combat, unit's (?<rest>first attack deals damage = \d+%) of unit's Atk minus foe's Res" to allies within (?<n>\d) spaces during combat/o,
         "For allies within \\k<n> spaces of unit, grants \\k<stats> to ally during combat. For allies within \\k<n> spaces of unit, if ally's Atk > foe's Res, " \
         "ally's \\k<rest> of ally's Atk minus foe's Res during combat",],
        [/Grants (?<stats>#{STATS}\+\d+) and the effect "(?<effect>reduces damage from foe's first attack by \d+%)" to allies within (?<n>\d) spaces during combat/o,
         'For allies within \k<n> spaces of unit, grants \k<stats> to ally and \k<effect> during combat',],
        [/when ally deals damage to foe during their combat, restores (?<n>\d+) HP to that ally/, 'if ally deals damage to foe during combat, restores \k<n> HP to ally during combat'],
        [/If unit is within (?<n>\d) spaces of an ally, for unit and allies within \k<n> spaces of unit, if Special cooldown count is at its maximum value after combat, grants Special cooldown count-1/,
         'After combat, if unit is within \\k<n> spaces of an ally, and if Special cooldown count is at its maximum value after combat, grants Special cooldown count-1 to unit. ' \
         "For allies within \\k<n> spaces of unit, if ally's Special cooldown count is at its maximum value after combat, grants Special cooldown count-1 to ally after combat",],
        [/grants (?<what>#{STATS}\+\d+|Special cooldown count-\d) and the following status to unit's support partner \(if any\): "(?<status>[^"]+)"/o,
         ->(m) { "grants #{m[:what]} to unit's support partner#{' for 1 turn' if m[:what].match?(/\A#{STATS}/o)} and grants \"#{m[:status].delete_suffix('.')}\" to unit's support partner for 1 turn." },],
        [/Allies within (?<n>\d) spaces gain: "Neutralizes effects that grant '(?<a>[^']+)' to foe or inflict '(?<b>[^']+)' on unit during combat\."/,
         'For allies within \k<n> spaces of unit, neutralizes effects that grant "\k<a>" to foe or inflict "\k<b>" on unit or ally during combat.',],
        [/on foe on the enemy team with the highest (?<best>\w+\+\w+) total and foes within (?<n>\d) spaces of that foe/,
         'on foes with the highest \k<best> total and foes within \k<n> spaces of those foes',],
        [/foes on the enemy team with the lowest (?<stat>\w+) and any foes within (?<n>\d) spaces of those foes(?: through their next actions)?/,
         'foes with the lowest \k<stat> and foes within \k<n> spaces of those foes through their next actions',],
        [/on foes in cardinal directions of unit with Res < unit's Res/, "on foes in cardinal directions with Res < unit's Res"],
        [/if any foes? (?:is|are) within #{ANY_THREE}, inflicts (?<what>[^.]+?) on those foes(?<through> through their next actions)?,? and (?<rest>[^.]+)/o,
         lambda { |m|
           "inflicts #{m[:what]} on foes within #{THREE}#{m[:through]}. #{m.pre_match[/At start of [^.,]+(?=, \z)/]}, if any foe is within #{THREE}, #{m[:rest]}"
         },],
        [/neutralizes any Penalty \(excluding Penalty effects inflicted at start of turn\) and grants (?<status>#{KEYWORD}) ?to unit/o,
         'neutralizes any 【Penalty】 on unit (excluding penalties inflicted at start of the same turn) and grants \k<status> to unit',],
        [/If (?<status>#{KEYWORD}) ?is active on any foes within #{THREE}, inflicts (?<stats>#{STATS}-\d+) on those foes during combat/o,
         "For foes within #{THREE}, if \\k<status> is active on foe, inflicts \\k<stats> on foe during combat",],
        [/to unit and target allies within (?<n>\d) spaces of unit for 1 turn/, 'to unit and certain target allies within \k<n> spaces of unit for 1 turn'],
        [/At start of combat for allies within (?<n>\d) spaces of unit, if the ally has Def > unit's Def or if unit has not entered combat during the current phase, grants (?<stats>#{STATS}\+\d) (?<rest>and "reduces damage from foe's first attack by \d+%" to those allies during combat|to those allies during combat and foe cannot make a follow-up attack)/o,
         ->(m) { by_defense(m) },],
        [/At start of unit's combat, if unit is not within (?<n>\d) spaces of any allies with Def > unit's Def or if unit is not adjacent to an ally, /,
         "If there is no ally within \\k<n> spaces of unit with Def > unit's Def or unit is not adjacent to an ally, ",],
        [/inflicts status on (?<who>target and foes within \d spaces? of target) restricting movement to 1 space/, 'inflicts "restricts movement to 1 space" on \k<who>'],
        [/grants (?<stats>#{STATS}\+\d+) to adjacent (?<kind>dragon|beast) allies/o, 'grants \k<stats> to \k<kind> allies within 1 space of unit'],
        [/if any foe's HP\+1 ≤ unit's HP and that foe's Special is ready, inflicts Special cooldown count\+2 on foe with the lowest HP among those foes/,
         "inflicts Special cooldown count+2 on the foes with the lowest HP among foes with HP < unit's HP and their Special ready",],
        [/if unit is within (?<n>\d) spaces of (?:any )?allies other than (?<kinds>dragon or beast|beast or dragon) allies, grants (?<stats>#{STATS}\+\d+) to unit and those allies for 1 turn/o,
         'if unit is within \k<n> spaces of an ally other than dragon or beast allies, grants \k<stats> to unit for 1 turn and ' \
         'grants \k<stats> to allies other than dragon or beast allies within \k<n> spaces of unit for 1 turn',],
        [/If 2 or more allies on your current team other than dragon or beast allies have total bonuses ≥ (?<n>\d+) \(excluding unit\), /,
         'If number of allies on the map other than dragon or beast allies with total bonuses ≥ \k<n> is ≥ 2, ',],
        [/Grants Special cooldown charge \+1 per attack during combat to unit and allies within (?<n>\d) spaces\. #{NO_STACK}/o,
         'Grants Special cooldown charge +1 to unit per attack during combat (only highest value applied; does not stack). For allies within \k<n> spaces of unit, ' \
         'grants Special cooldown charge +1 to ally per attack during combat (only highest value applied; does not stack).',],
        [/grants (?<status>#{KEYWORD}) ?and (?<charge>Special cooldown charge \+1 per attack during combat) to unit for 1 turn\. #{NO_STACK}/o,
         'grants \k<status> and "\k<charge> (only highest value applied; does not stack)" to unit for 1 turn.',],
        [/restores (?<n>\d+) HP to allies within (?<within>\d) spaces of unit and target after movement, then neutralizes any 【Penalty】 on those allies\. \(Includes unit and target\. Does not stack[^)]*\)/,
         'restores \k<n> HP to unit, target, and allies within \k<within> spaces of either of them after movement and ' \
         'neutralizes any 【Penalty】 on unit, target, and allies within \k<within> spaces of either of them after movement.',],
        [/If unit's (?<hp>HP ≤ \d+%), allies can move to a space adjacent to unit/, "If unit's \\k<hp>, allies can move to any space within 1 spaces of unit"],
      ].freeze

      # --- the effects
      EFFECTS = [
        [/If foe's attack triggers unit's Special and Special has the "reduces damage by X%" effect, Special triggers twice, then reduces damage by (?<n>\d+)\. (?<note>\(Example: .+?\)) Each Special trigger is calculated as a separate activation/m,
         "Unit's damage-reducing Special triggers twice, then reduces damage by \\k<n> \\k<note>",],
        [/restores HP = X% of unit's max HP/, "restores X% of unit's maximum HP"],
        [/, and unit gains (?<status>"[^"]+") for 1 turn/, ', and grants \k<status> to unit for 1 turn'],
        [/(?<=effects that guarantee foe's follow-up attacks) or (?=prevent unit's follow-up attacks)/, ' and effects that '],
        [/grants (?<stats>#{STATS})\+X to unit and inflicts \k<stats>-X on foe during combat\. \(X = current bonus on each of foe's stats\.\) Calculates each stat effect independently/o,
         "grants bonus to unit's \\k<stats> = current bonus on each of foe's stats and inflicts penalty on foe's \\k<stats> = current bonus on each of foe's stats during combat",],
        [/grants bonus to unit's (?<stats>#{STATS}) and inflicts penalty on foe's \k<stats> during combat = current bonus on each of foe's stats/o,
         "grants bonus to unit's \\k<stats> = current bonus on each of foe's stats and inflicts penalty on foe's \\k<stats> = current bonus on each of foe's stats during combat",],
        [/grants (?<stats>#{STATS})\+(?<n>\d+) and bonus to \k<stats> during combat = current bonus on unit's \k<stats>/o,
         "grants \\k<stats>+\\k<n> to unit and grants bonus to unit's \\k<stats> = current bonus on each of unit's stats during combat",],
        [%r{(?<=current bonus on each of )unit's Atk/Spd/Def(?=\.)}, "unit's stats"],
        [/After Special triggers, unit's next attack deals damage = (?<n>\d+)% of unit's Atk\. \(Boost resets at the end of combat\.\)/,
         "Unit's next attack after its own Special deals +\\k<n>% of unit's Atk damage.",],
        [/If foe has the "attacks twice" effect, grants (?<count>Special cooldown count-\d to unit) after first Special trigger per combat/,
         "If foe triggers the \"attacks twice\" effect, grants \\k<count> after unit's first Special",],
        [/(?<=grants Special cooldown charge \+1) to unit(?= per unit's attack)/, ''],
        [/reduces damage dealt to unit by (?<n>\d+) when foe's attack triggers unit's Special\. \(Excludes Miracle\.\)/, "reduces damage by \\k<n> more with unit's damage-reducing Special during combat."],
        [/ on foe and also neutralizes /, ' on foe and neutralizes '],
        [/deals damage during combat = (?<n>\d+)% of difference between Res stats \(unit's Res minus foe's Res\) and reduces damage from foe's attacks by \k<n>% of that difference\. \(Excluding area-of-effect Specials\. Min: 0, max: (?<max>\d+)\.\)/,
         "deals damage = \\k<n>% of unit's Res advantage (max \\k<max>) and reduces damage from foe's attacks by \\k<n>% of unit's Res advantage (max \\k<max>) during combat (excluding area-of-effect Specials).",],
        [/triggers the following effect when determining weapon triangle:\s+if foe is counted as blue, unit is counted as green \(if number of spaces from unit's space to foe's space ≤ 3, this effect triggers in up to 2 combat instances per turn; otherwise, this effect triggers any number of times(?:[^()]|\([^()]*\))*\)/,
         'counts as green against blue foes',],
        [/If foe initiates combat, counts as green against blue foes/, ->(_) { green_against_blue }],
        [/before unit's first attack, grants Special cooldown count-X (?<x>\([^)]*\)) to unit/, "grants Special cooldown count-X to unit before unit's first attack during combat \\k<x>"],
        [/deals \+(?<n>\d+) damage (?:to foe )?per unit's attack, including when dealing damage with a Special triggered before combat/,
         'unit deals +\k<n> damage (including when dealing damage with a Special triggered before combat)',],
        [/grants Special cooldown charge \+1 and deals \+(?<n>\d+) damage per unit's attack/, "grants Special cooldown charge +1 per unit's attack and unit deals +\\k<n> damage during combat"],
        [/disables non-Special effects that "reduce damage by X%" \(excluding those inflicted on unit's area-of-effect Specials\)/,
         'neutralizes "reduces damage by X%" effects from foe\'s non-Special skills (excluding area-of-effect Specials)',],
        [/grants (?<stats>#{STATS}\+\d+) and Special cooldown charge \+1 per foe's attack during combat/o, "grants \\k<stats> to unit and grants Special cooldown charge +1 per foe's attack during combat"],
        [/Boosts damage by 10\. If unit is adjacent to an ally, boosts damage by 25 instead/, 'Boosts damage by 10. If unit is adjacent to an ally, boosts damage by 15'],
        [/Effective against dragons\./, 'Effective against dragon foes.'],
        [/both unit and foe cannot make a follow-up attack/, 'unit cannot make a follow-up attack and foe cannot make a follow-up attack'],
        [/grants Atk\+4, Spd\+6, and bonus to unit's Atk = /, "grants Atk+4 to unit, grants Spd+6 to unit, and grants bonus to unit's Atk = "],
      ].freeze

      # --- the amounts
      AMOUNTS = [
        [/number of 【Bonus】 and 【Penalty】 effects active on unit × (?<n>\d), \+ (?<m>\d); excludes stat bonuses and stat penalties/,
         'number of 【Bonus】 effects and 【Penalty】 effects active on unit, excluding stat bonuses and stat penalties, × \k<n>, + \k<m>',],
        [/(?<=before combat|at start of combat)\. \(Maximum penalty of -(?<n>\d+)\.\)/, ' (max \k<n>, min 0).'],
        [/percentage = difference between unit's Atk and foe's Atk \(min\. 0\) \+ difference between foe's max HP and foe's current HP at start of combat, × 3 \(max\. 30\)/,
         "percentage = unit's Atk advantage + damage dealt to foe at start of combat, × 3 (max 30)",],
        [/grants (?<stats>#{STATS}\+\d+) during combat and bonus to unit's Atk during combat = (?<n>\d+)% of the current HP of the ally with the second-lowest current HP at start of combat \(excludes unit; maximum bonus of (?<max>\d+)[^)]*\)/o,
         "grants \\k<stats> to unit and grants bonus to unit's Atk = \\k<n>% of the second-lowest HP among allies on the map (max \\k<max>) during combat",],
        [/based on the number of the following conditions that apply × (?<n>\d) \(max: (?<max>\d)\):\s+- An ally is within 3 spaces of unit\. - Another foe is within 2 spaces of target\. - A 【Bonus】 is active on unit\. - A 【Penalty】 is active on foe/,
         '= number of these conditions which apply × \k<n> (max \k<max>)',],
        [/= total (?<stats>\w+\+\w+) bonuses on ally with the highest total \k<stats> bonuses within (?<n>\d) spaces/, '= highest total \k<stats> bonuses among allies within \k<n> spaces of unit'],
        [/= X × (?<n>\d), \+ (?<m>\d) \(X = (?<count>number of allies within \d spaces); maximum bonus of \+(?<max>\d+)\)/, '= \k<count> of unit × \k<n>, + \k<m> (max \k<max>)'],
        [/the highest value between the total bonuses of target and the total bonuses of an ally within (?<n>\d) spaces of unit/, 'highest total bonuses among target and allies within \k<n> spaces of unit'],
        [/by percentage = number of staff or dragon allies within (?<n>\d) spaces of unit × (?<by>\d+), and also, if unit's Res > foe's Res, difference between stats × (?<m>\d) \(max (?<a>\d+)%; total max (?<b>\d+)%\)/,
         "by percentage = X (X = Y + number of staff or dragon allies within \\k<n> spaces of unit × \\k<by>; max \\k<b>; Y = unit's Res advantage × \\k<m>; max \\k<a>)",],
        [/ = (?<expr>\d+ - foe's max Special cooldown count value × 2)\. \(Minimum penalty of (?<n>\d)\. If foe does not have a Special skill, penalty = \k<n>\.\)/,
         ' = X (X = \k<expr>; min \k<n>; if foe does not have a Special skill, X = \k<n>).',],
        [%r{= total of the greater between unit's current bonus or foe's current penalty to Atk/Spd/Def/Res\. \(Calculates each value independently\. Excluding area-of-effect Specials\.\)},
         "= total of the greater of unit's bonus or foe's penalty on each stat (excluding area-of-effect Specials).",],
        [/= (?<n>\d+)% of total bonuses on unit during combat \(max -(?<max>\d+)\)/, '= \k<n>% of total bonuses on unit (max \k<max>) during combat'],
        [/(?<=unit's max Special cooldown count value), rounded down/, ''],
      ].freeze

      # `Grants the following effects based on the number of ...: ≥ 2 allies, <effect>; ≥ 3 allies, <effect>`,
      # `based on ...: If ≥ 1, <effect>. If ≥ 2, <effect>.`: like the tiers of `Restatements`
      BASED_ON = /(?:Grants (?:the following )?effects|the following effects will occur(?: during combat)?) based on (?:the )?(?:value of )?(?<what>[^:.]+?):\s+(?<tiers>(?:[Ii]f )?(?:≥|=|≤) [^.]+(?:\.\s+If ≥ [^.]+)*)(?:\.")?/
      COUNTS = [
        [/number of allies within (?<n>\d) spaces(?: of unit)?/, 'number of allies within \k<n> spaces of unit'],
        [/number of foes within (?<n>\d) spaces of target \(excluding target\)/, 'number of foes within \k<n> spaces of target'],
        [/number of movement types on the current team \(excluding unit\)/, 'number of movement types among allies on the map'],
        [/total bonuses on unit \+ value of total penalties on foe/, 'total bonuses on unit + total penalties on foe'],
      ].freeze

      EFFECT_GRAMMAR = [
        [/\A(?:unit|ally)'s first attack(?: during combat)? deals damage = (?<expr>.+)\z/i,
         ->(m) { { 'type' => 'damage', 'value' => Values.parse(m[:expr]), 'on' => 'first' } },],
      ].freeze

      CONDITION_GRAMMAR = [
        [/\A(?<compare>unit's \w+ [≥=≤] foe's \S+) in combat\z/, ->(m) { Conditions.parse(m[:compare]).merge('at' => 'combat') }],
        [/\Afoe is (?<no>not )?in a cardinal direction of unit\z/, ->(m) { { 'type' => 'cardinal', 'who' => 'foe', 'negated' => m[:no] && true }.compact }],
        [/\Atotal bonuses on unit \+ total penalties on foe (?<op>[≤≥=]) (?<n>\d+)\z/,
         lambda { |m|
           expr = 'total bonuses on unit + total penalties on foe'
           { 'type' => 'count_compare', 'expr' => expr, 'formula' => Formula.parse(expr), 'op' => m[:op], 'value' => m[:n].to_i }
         },],
        [/\Ait is turn (?<n>\d)\z/, ->(m) { { 'type' => 'turn', 'op' => '=', 'value' => m[:n].to_i } }],
        [/\Ait is turn 2 or turn 4 onward\z/,
         ->(_) { { 'any' => [['=', 2], ['≥', 4]].map { |op, n| { 'type' => 'turn', 'op' => op, 'value' => n } } } },],
        [/\Athe skill owner has allies with ≥ (?<n>\d) movement types\z/,
         ->(m) { Conditions.parse("number of movement types among allies on the map ≥ #{m[:n]}").merge('who' => 'owner') },],
        [/\Aat least (?<n>one|\d) all(?:y has|ies have) been defeated\z/, ->(m) { { 'type' => 'allies_defeated', 'op' => '≥', 'value' => m[:n] == 'one' ? 1 : m[:n].to_i } }],
        [/\Athe foes within 3 rows or 3 columns are enough for the enemy team\z/, ->(_) { enough_foes }],
        [/\Athere is no ally within (?<n>\d) spaces of unit with Def > unit's Def\z/,
         lambda { |m|
           { 'type' => 'target_exists', 'negated' => true, 'target' => { 'who' => 'allies', 'within' => m[:n].to_i, 'filter' => { 'stat' => 'def', 'op' => '>' } } }
         },],
        [/\Athe skill owner has not entered combat during the current phase\z/,
         ->(_) { { 'type' => 'entered_combat_this_phase', 'who' => 'owner', 'negated' => true } },],
        [/\Aunit is within (?<n>\d) spaces of an ally other than dragon or beast allies\z/,
         ->(m) { { 'type' => 'near_ally', 'who' => 'unit', 'within' => m[:n].to_i, 'other_than' => %w[dragon beast] } },],
        [/\Aally's Special cooldown count is at its maximum value after combat\z/,
         ->(_) { { 'type' => 'special_cooldown_max', 'who' => 'ally', 'at' => 'after_combat' } },],
      ].freeze

      TARGET_GRAMMAR = [
        [/\Aallies within (?<n>\d) spaces of unit with Def (?<op>[>≤]) unit's Def\z/,
         ->(m) { { 'who' => 'allies', 'within' => m[:n].to_i, 'filter' => { 'stat' => 'def', 'op' => m[:op] } } },],
        [/\Afoes with the lowest (?<stat>\w+) and foes within (?<n>\d) spaces of those foes\z/,
         ->(m) { { 'who' => 'foes', 'map' => true, 'lowest' => Vocabulary.stats(m[:stat]), 'splash' => m[:n].to_i } },],
        [/\Athe foes with the lowest HP among foes with HP < unit's HP and their Special ready\z/,
         ->(_) { { 'who' => 'foes', 'map' => true, 'lowest' => ['hp'], 'filter' => { 'stat' => 'hp', 'op' => '<' }, 'special_ready' => true } },],
        [/\A(?<kind>dragon|beast) allies within 1 space of unit\z/, ->(m) { { 'who' => 'allies', 'within' => 1, 'weapons' => [m[:kind]] } }],
        [/\Aallies other than dragon or beast allies within (?<n>\d) spaces of unit\z/,
         ->(m) { { 'who' => 'allies', 'within' => m[:n].to_i, 'other_than' => %w[dragon beast] } },],
        [/\Aallies on the map other than dragon or beast allies with total bonuses ≥ (?<n>\d+)\z/,
         ->(m) { { 'who' => 'allies', 'map' => true, 'other_than' => %w[dragon beast], 'total_bonuses' => m[:n].to_i } },],
        [/\Aunit, target, and allies within (?<n>\d) spaces of either of them(?: after movement)?\z/,
         ->(m) { { 'who' => 'allies', 'include' => 'unit_and_target', 'within' => m[:n].to_i, 'of' => 'unit_and_target' } },],
      ].freeze

      TERMS = [
        [%r{\Atotal (?<stats>\w+(?:/\w+)+) (?<kind>bonuses|penalties) on (?<who>unit|foe)\z},
         ->(m) { { 'total' => Formula::KINDS.fetch(m[:kind]), 'of' => [m[:who]], 'stats' => Vocabulary.stats(m[:stats]) } },],
        [/\Athe second-lowest HP among (?<area>.+)\z/, ->(m) { Formula.among({ 'nth_lowest_hp' => 2 }, m[:area]) }],
        [/\Adamage dealt to foe at start of combat\z/, ->(_) { { 'damage_taken' => 'foe', 'at' => 'start_of_combat' } }],
        [/\Anumber of movement types among (?<area>.+)\z/, ->(m) { Formula.among({ 'move_types' => true }, m[:area]) }],
        [/\Ahighest total bonuses among target and (?<area>allies .+)\z/,
         ->(m) { { 'greatest' => [{ 'total' => 'bonus', 'of' => ['foe'] }, Formula.among({ 'total' => 'bonus' }, m[:area])] } },],
        [/\Atotal of the greater of unit's bonus or foe's penalty on each stat\z/, ->(_) { best_of_each_stat }],
        [/\Anumber of these conditions which apply\z/, ->(_) { { 'conditions' => kormt_conditions } }],
        [/\Aunit's Atk minus foe's Res\z/, ->(_) { Formula.minus(Formula.stat('unit', 'Atk'), Formula.stat('foe', 'Res')) }],
        [/\Aally's Atk minus foe's Res\z/, ->(_) { Formula.minus(Formula.stat('ally', 'Atk'), Formula.stat('foe', 'Res')) }],
      ].freeze

      TABLES = [CONDITIONS, GROUPS, EFFECTS, AMOUNTS].freeze

      module_function

      def normalize(text)
        based_on(TABLES.reduce(text) { |result, table| Phrasings.rewrite(result, table) })
      end

      def based_on(text)
        text.gsub(BASED_ON) do
          match = ::Regexp.last_match
          tiers = match[:tiers].split(/(?<=\w|\)|%)\.\s+(?=If ≥)|[;,]"? (?:and )?(?=(?:if )?≥ \d)/).map { |tier| one_tier(tier) }
          "the following effects will occur based on #{Phrasings.rewrite(match[:what], COUNTS)}: #{tiers.join('; ')}"
        end
      end

      # `"foe cannot counterattack."`: the quotes are only around the effect
      def one_tier(text)
        text = text.sub(/\A(?:[Ii]f )?(?=[≥=≤])/, 'if ')
        text.sub(/(?<=, )"(?<effect>[^"]+?)[.,]?"?\z/, '\k<effect>').sub(/, and also,?\z/, '')
      end

      # The ally with more Def than unit has the effects anyway, the others only when unit has not fought.
      def by_defense(match)
        near = "allies within #{match[:n]} spaces of unit"
        rest = match[:rest][/reduces damage [^"]+/] || 'foe cannot make a follow-up attack'
        effects = "grants #{match[:stats]} to ally and #{rest} during combat"
        "For #{near} with Def > unit's Def, #{effects}. " \
          "For #{near} with Def ≤ unit's Def, if the skill owner has not entered combat during the current phase, #{effects}"
      end

      def healing_for_all(match)
        heal = "deals damage to foe during combat, restores #{match[:n]} HP to"
        "If ≥ #{match[:k]}, when unit #{heal} unit #{match[:note]}. For allies within #{match[:within]} spaces of unit, " \
          "if the skill owner has allies with ≥ #{match[:k]} movement types, and if ally #{heal} ally during combat"
      end

      def green_against_blue
        far = "foe initiates combat and the number of spaces from unit's space to foe's space ≥ 4"
        near = "it is unit's first or second combat this turn initiated by foe where the number of spaces from unit's space to foe's space ≤ 3"
        "If #{far}, or if #{near}, grants weapon-triangle advantage against blue foes during combat"
      end

      # `X = 1 when there are ≤ 2 foes on the enemy team, X = 2 when there are 3-5 foes, and X = 3 when there are ≥ 6 foes`
      def enough_foes
        near = 'foes within 3 rows or 3 columns centered on unit'
        all = 'foes on the map'
        cases = [[[all, '≤', 2], [near, '≥', 1]], [[all, '≥', 3], [all, '≤', 5], [near, '≥', 2]], [[all, '≥', 6], [near, '≥', 3]]]
        { 'any' => cases.map { |items| { 'all' => items.map { |what, op, n| Conditions.count_compare(what, op, n) } } } }
      end

      def best_of_each_stat
        { 'sum' => %w[atk spd def res].map do |stat|
          { 'greatest' => [{ 'total' => 'bonus', 'of' => ['unit'], 'stat' => stat }, { 'total' => 'penalty', 'of' => ['foe'], 'stat' => stat }] }
        end }
      end

      def kormt_conditions
        [{ 'type' => 'near_ally', 'who' => 'unit', 'within' => 3 },
         { 'type' => 'target_exists', 'target' => { 'who' => 'foes', 'within' => 2, 'of' => 'foe' } },
         { 'type' => 'status_active', 'who' => 'unit', 'status' => 'Bonus' },
         { 'type' => 'status_active', 'who' => 'foe', 'status' => 'Penalty' },]
      end
    end
  end
end
