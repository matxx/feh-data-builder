# frozen_string_literal: true

module FehSkillEffects
  module Description
    # The wordings of book 8, written like those of the later books. They are read first: the result can still be
    # reworded by `Variants` and the other modules.
    module Rewordings
      STATS = Vocabulary::STATS
      KEYWORD = Vocabulary::KEYWORD
      ALL_STATS = 'Atk/Spd/Def/Res'
      AT_MAX = 'Special cooldown count is at its maximum value'
      BONDED = 'the 【Bonded】 effect active'
      PIERCE = '"reduces damage by X%" effects from foe\'s non-Special skills'
      THREE = '3 rows or 3 columns centered on unit'

      # --- moments and conditions
      CONDITIONS = [
        [/(?<=Special cooldown charge)(?=[+-][X\d])/, ' '],
        [/(?<than>[≥≤<>] (?:unit|foe)'s (?:Atk|Spd|Def|Res))(?: at start of combat)? (?<sign>[+-]) (?<n>\d+)/, '\k<than>\k<sign>\k<n>'],
        [/Special cooldown count value is at its maximum(?! value)/, 'Special cooldown count is at its maximum value'],
        [/At the start of turns (?<a>\d) through (?<b>\d), /, 'At start of turn, if it is turns \k<a> through \k<b>, '],
        [/During turns (?<a>\d) through (?<b>\d), for (?<who>[^,]+), grants (?<stats>#{STATS}\+\d+), and also, if (?<rest>[^.]+?) to ally before their first attack during their combat/o,
         'For \\k<who>, if it is turns \\k<a> through \\k<b>, grants \\k<stats> to ally during combat. For \\k<who>, if it is turns \\k<a> through \\k<b>, ' \
         "and if \\k<rest> to ally before ally's first attack during combat",],
        [/On turns (?<a>\d) through (?<b>\d), (?=grants)/, 'If it is turns \k<a> through \k<b>, '],
        [/If foe with Range = (?<n>\d) initiates combat, /, "If foe initiates combat and foe's Range = \\k<n>, "],
        [/(?<=foe's HP ≥ 75% at start of combat) and (?=if unit's)/, ', and '],
        [/(?<=foe's HP ≥ 75% at start of combat), when unit's Special triggers, neutralizes/, ', when Special triggers, neutralizes'],
        [/(?<=attack can trigger unit's Special), when unit's Special triggers \(excluding area-of-effect Specials\), /, ', when Special triggers, '],
        [/if foe (?:is not equipped with a Special|does not have a Special skill), then /, 'if foe does not have a Special skill, '],
        [/If unit's Special is triggered before combat, /, 'If unit\'s area-of-effect Special triggered, '],
        [/If (?<status>【Bonus】) ?is active on unit or an ally within (?<n>\d) spaces of unit, /,
         'If \k<status> is active on unit or unit is within \k<n> spaces of an ally with the \k<status> effect active, ',],
        [/If (?<status>#{KEYWORD}) ?is active on any foes within #{THREE}, inflicts (?<stats>#{STATS}-\d+) and Special cooldown charge -1 per attack (?<note>\([^)]*\)) on those foes during their combat/o,
         "For foes within #{THREE}, if \\k<status> is active on foe, inflicts \\k<stats> on foe and " \
         'inflicts Special cooldown charge -1 on foe per attack during combat \k<note>',],
        [/if unit's HP ≤ 99% and unit initiates combat, or number of spaces from unit's start position to end position ≥ (?<n>\d) and unit initiates combat, /,
         "if unit initiates combat, and if unit's HP ≤ 99% or the number of spaces from start position to end position ≥ \\k<n>, ",],
        [/(?<=, )and also, if unit initiates combat, (?<first>[^.]+? during combat), and if number of spaces from unit's start position to end position ≥ (?<n>\d), unit attacks twice/,
         'and also, if unit initiates combat, \k<first>, and also, if unit initiates combat and the number of spaces from start position to end position ≥ \k<n>, unit attacks twice',],
        [/(?<=if unit's HP ≥ 25%), foe's attack can trigger foe's Special, and unit's Res ≥ (?<than>foe's Res\+\d+), /,
         ", and if foe's attack can trigger foe's Special, and if unit's Res ≥ \\k<than>, ",],
        [/If unit initiates combat with HP ≥ (?<n>\d+)% and (?=unit has an area)/, "If unit initiates combat, and if unit's HP ≥ \\k<n>%, and if "],
        [/, and also if unit's attack can trigger/, ", and also, if unit's attack can trigger"],
        [/(?<=if unit's HP ≥ 25%) (?=grants)/, ', '],
        [/if unit's HP = 100% at start of turn, grants additional /, "if unit's HP = 100%, grants "],
        [/(?<who>unit|ally)'s HP ≤ (?<n>\d+)% when triggering their Special/, "\\k<who>'s HP ≤ \\k<n>% when Special triggers"],
        [/If unit initiates combat against a foe that can counter and (?=unit's HP)/, 'If unit initiates combat, and if foe can counter, and if '],
        [/At start of turn, if (?<low>unit's HP ≤ \d+%) and unit's attack can trigger their Special, (?<count>grants Special cooldown count-1), and (?<more>deals \+\d+ damage when Special triggers)/,
         "At start of turn, if \\k<low> and unit's attack can trigger unit's Special, \\k<count> to unit. If \\k<low>, \\k<more>",],
        [/If (?<near>number of allies adjacent to unit ≤ \d), (?<rest>inflicts [^.]+? \([^)]+\)), and if (?<if>unit initiates combat), (?<action>grants another action to unit after combat)/,
         'If \k<near>, \k<rest>. If \k<near> and \k<if>, \k<action>',],
        [/(?<=after combat), and (?<status>inflicts #{KEYWORD} ?on) target through its next action/o, '. If unit initiates combat, after combat, \k<status> target through its next action'],
        [/, and after combat, (?<heal>restores \d+ HP to unit), and also, if #{AT_MAX}/o, ", and after combat, \\k<heal>, and also, after combat, if unit's #{AT_MAX}"],
        [/, and after combat, (?<heal>restores \d+ HP to unit), and also, if unit's #{AT_MAX}/o, ", and after combat, \\k<heal>, and also, after combat, if unit's #{AT_MAX}"],
        [/If unit triggers Special during the current turn, /, 'If unit\'s Special triggered on the current turn, '],
        [/(?<=centered on unit) after unit's movement (?=through)/, ' '],
        [/(?<=or targets unit) after unit has already performed an action, /, ', and if unit has already acted, '],
        [/(?<=from unit to foe × 3), - 5\), and if (?=#{KEYWORD} ?is not active on foe)/o, ', -5) and '],
        [/If foe has any (?:【Penalty】|Penalty) ?effects active/, 'If 【Penalty】 is active on foe'],
        [/If unit's HP ≤ (?<n>\d+)% or if unit has entered combat or used an Assist skill during the current turn, allies can move to a space/,
         "If unit's HP ≤ \\k<n>%, or if unit entered combat on the current turn, or if unit used an Assist skill on the current turn, allies can move to any space",],
        [/If unit is on a team with their support partner or if an ally has an active 【Bonded】 effect, for unit, support partner, and any allies with an active 【Bonded】 effect, when Special triggers, neutralizes foe's (?<what>#{PIERCE}) during combat/o,
         "If unit is on a team with unit's support partner or if there are 1 or more allies on the map with #{BONDED}, when Special triggers, neutralizes \\k<what> during combat. " \
         "For support partner and allies with #{BONDED}, when ally's Special triggers, neutralizes \\k<what> during combat",],
        [/within (?<n>\d) spaces of a support partner or an ally with an active 【Bonded】 effect, and unit or foe's Special is ready or triggered/,
         "within \\k<n> spaces of a support partner or unit is within \\k<n> spaces of an ally with #{BONDED}, and if unit's or foe's Special is ready or triggered",],
      ].freeze

      # --- the units concerned
      GROUPS = [
        [/Grants (?<stats>#{STATS}\+\d+) to (?<who>allies within (?:\d+ spaces|\d rows or \d columns centered on unit))(?: of unit)? during (?:their )?combat,? and restores (?<n>\d+) HP to those allies after their combat/o,
         ->(m) { "For #{m[:who].sub(/spaces\z/, 'spaces of unit')}, grants #{m[:stats]} to ally during combat and restores #{m[:n]} HP to ally after combat" },],
        [/(?<=\. )Restores (?<n>\d+) HP to (?<who>allies within \d+ spaces of unit) after their combat/, 'For \k<who>, restores \k<n> HP to ally after combat'],
        [/Grants (?<stats>#{STATS}\+\d+) and ["“](?<rest>inflicts Special cooldown charge -1 on foe per attack)["”] to (?<who>allies within \d+ spaces of unit) during combat/o,
         'For \k<who>, grants \k<stats> to ally and \k<rest> during combat',],
        [/Grants (?<stats>#{STATS}\+\d+) and "(?<rest>reduces the percentage of foe's non-Special) 'reduce damage by X%' (?<by>skills by \d+%) \((?<note>[^)]+)\)" to (?<who>allies within 7 rows and 7 columns centered on unit) during combat/o,
         'For \k<who>, grants \k<stats> to ally and \k<rest> "reduce damage by X%" \k<by> during combat (\k<note>)',],
        [/Grants (?<stats>#{STATS}\+\d+) to (?<who>allies within 5 rows and 5 columns centered on unit) and (?<rest>neutralizes effects that inflict "Special cooldown charge -X" on) those allies/o,
         'For \k<who>, grants \k<stats> to ally and \k<rest> unit or ally',],
        [/to unit and to any ally with max HP < unit's max HP/, "to unit and grants Special cooldown count-1 to allies on the map with max HP < unit's max HP"],
        [/nearest foe and foes within (?<n>\d) spaces of them/, 'nearest foes and foes within \k<n> spaces of those foes'],
        [/if there is only 1 ally who has the highest (?<stat>\w+), grants (?<status>#{KEYWORD}) ?to that ally/o,
         'grants \k<status> to the one ally with the highest \k<stat>',],
        [/(?<=if unit is not on a team with )support partner and (?=grants)/, "unit's support partner, "],
        [/for the closest foes within (?<n>\d) spaces of unit and foes within (?<m>\d) spaces of those foes, if any foe's Res < unit's Res, inflicts (?<status>#{KEYWORD}) ?on that foe/o,
         "inflicts \\k<status> on closest foes within \\k<n> spaces of unit and foes within \\k<m> spaces of those foes with Res < unit's Res",],
        [/inflicts (?<status>#{KEYWORD}) ?and status preventing counterattacks on foes with the lowest (?<stat>\w+) with Range = 1 and foes with the lowest \k<stat> with Range = 2 among closest foes and any foe within (?<n>\d) spaces of those foes \(status preventing counterattacks is through their next actions\)/o,
         'inflicts \k<status> on the foes with the lowest \k<stat> of each Range among closest foes and foes within \k<n> spaces of those foes and ' \
         'inflicts status preventing counterattacks on the foes with the lowest \k<stat> of each Range among closest foes and foes within \k<n> spaces of those foes through their next actions',],
        [/grants the following to unit and infantry and armored allies within (?<n>\d) spaces: "(?<a>unit cannot be slowed by terrain) (?<note>\([^)]*\))" and "(?<b>unit can move 1 extra space) \(does not stack\)"/,
         'grants "\k<a>" to unit, grants "\k<a>" to infantry and armored allies within \k<n> spaces of unit, grants "\k<b>" to unit, and ' \
         'grants "\k<b>" to infantry and armored allies within \k<n> spaces of unit',],
        [/(?<=grants "unit can move 1 extra space" to unit, )to (?<a>infantry allies with [^,]+), and to (?=armored)/, '\k<a>, and '],
        [/to unit, allies within (?<n>\d) spaces of unit, and allies in a support-partner pair on player's team \(excluding with unit\)/,
         'to unit and allies within \k<n> spaces of unit or in a support-partner pair',],
        [/and an additional bonus to unit's (?<stats>#{STATS}) = number of allies granted (?<status>#{KEYWORD}) ?\(excluding unit\)/o,
         "and grants bonus to unit's \\k<stats> = number of allies on the map with the \\k<status> effect active",],
        [/for (?<who>unit and allies within \d spaces of unit), converts penalties on that unit or ally into bonuses, and also, neutralizes two (?<what>【Penalty】) effects on that unit or ally, excluding stat penalties/,
         'converts stat penalties on \k<who> into bonuses, and neutralizes two \k<what> effects on \k<who>',],
        [/For allies within (?<n>\d) spaces of unit with (?<status>"neutralizes [^"]+") active, grants (?<stats>#{STATS})\+(?<plus>\d+), neutralizes penalties to \k<stats>, and neutralizes effects that prevent those allies' counterattacks during their combat/o,
         "For allies within \\k<n> spaces of unit with the \\k<status> effect active, grants \\k<stats>+\\k<plus> to ally, neutralizes ally's penalties to \\k<stats>, and " \
         "neutralizes effects that prevent ally's counterattacks during combat",],
        [/if there is an ally within (?<n>\d) spaces of unit with (?<status>"neutralizes [^"]+") active/, 'if unit is within \k<n> spaces of an ally with the \k<status> effect active'],
        [/if any foes in cardinal directions of unit have Res < unit's Res\+(?<n>\d), inflicts (?<status>#{KEYWORD}) ?on those foes/o,
         "inflicts \\k<status> on foes in cardinal directions with Res < unit's Res+\\k<n>",],
        [/if any foes within 3 rows or 3 columns have ≥ (?<n>\d) (?:【Bonus】|Bonus) ?effects active, excluding stat bonuses, neutralizes those effects/,
         "neutralizes all 【Bonus】 effects (excluding stat bonuses) on foes within #{THREE} with ≥ \\k<n> Bonus effects",],
        [/grants the (?:【Bonus】|Bonus) ?effects active on the foe with the most (?:【Bonus】|Bonus) ?effects active \(excluding stat bonuses\) to unit and allies within (?<n>\d) spaces for 1 turn, and neutralizes (?:【Bonus】|Bonus) ?effects active on that foe/,
         'grants the 【Bonus】 effects of the foe with the most Bonus effects to unit and allies within \k<n> spaces of unit for 1 turn, and ' \
         'neutralizes all 【Bonus】 effects (excluding stat bonuses) on the foe with the most Bonus effects',],
        [/inflicts (?:【Penalty】|Penalty) ?effects active on unit on closest foes and any foe within (?<n>\d) spaces of those foes, and neutralizes any (?:【Penalty】|Penalty) ?effects active on unit/,
         'inflicts the 【Penalty】 effects of unit on closest foes and foes within \k<n> spaces of those foes, and neutralizes any 【Penalty】 on unit',],
        [/grants the following effect to unit and target allies \((?<note>if support partner is on player team, targets any support partner within (?<n>\d) spaces of unit; otherwise, [^)]+)\): if #{AT_MAX}, grants Special cooldown count-(?<a>\d); if #{AT_MAX} - 1, grants Special cooldown count-(?<b>\d)/o,
         lambda { |m|
           [[m[:a], nil], [m[:b], ' - 1']].map do |count, minus|
             "grants Special cooldown count-#{count} to unit and certain target allies within #{m[:n]} spaces of unit with Special cooldown count at its maximum value#{minus} (#{m[:note]})"
           end.join('. At start of turn, if unit\'s HP ≥ 25%, ')
         },],
        [/If foe within (?<n>\d) spaces of (?:this )?unit triggers Canto, inflicts (?<status>【Canto Control】) ?on (?:that )?foe/,
         'Inflicts \k<status> on foes that trigger Canto within \k<n> spaces of unit',],
        [/Prevents "after start-of-turn skills trigger, action ends immediately" status effects from being inflicted on (?<who>unit and allies within \d spaces of unit)/,
         "Protects the action of \\k<who> from foe's skills that end it",],
        [/For (?<who>unit and allies within \d spaces of unit), neutralizes "action ends immediately" effects from foe's skills or the "after start-of-turn skills trigger, action ends immediately" status/,
         "Protects the action of \\k<who> from foe's skills that end it",],
        [/(?<=skills by Y%) (?<y>\(if foe's Def ≥ foe's Res at start of combat, Y = \d+; otherwise, Y = \d+\)) during combat(?: \(excluding area-of-effect Specials\))?/, ' during combat \k<y>'],
        [/(?<=nearest foes within )(?<n>\d) spaces of unit and foes within (?<m>\d) spaces of those foes equipped with a skill that can trigger the Savior effect/,
         '\k<n> spaces of unit and foes within \k<m> spaces of those foes with a Savior skill',],
      ].freeze

      # --- the effects
      EFFECTS = [
        [/unit deals (?<x>[XYZ]) damage(?! to)/, 'unit deals +\k<x> damage'],
        [/deals (?<x>[XYZ]) damage \((?<def>\k<x> = )total number of Bonuses and Penalties active on foe and any foe within (?<n>\d) spaces of foe,/,
         'unit deals +\k<x> damage (\k<def>number of Bonus effects and Penalty effects active on target and foes within \k<n> spaces of target,',],
        [/(?<=unit's next attack deals damage = total damage reduced)(?<first> from foe's first attack)? (?<note>\(by any source, [^)]+\))(?=, and restores)/, '\k<first> \k<note> during combat'],
        [/When Special triggers, reduces damage from foe's attack by (?<n>\d+)%\. \(Special triggers only if (?<if>unit's Spd ≥ foe's Spd-\d+)\.?\)/,
         "When Special triggers, if \\k<if>, reduces damage from foe's attack by \\k<n>%.",],
        [/, and also, if foe's attack triggers foe's Special, (?<reduces>reduces damage from foe's attacks by [^(.]+ during combat \(excluding area-of-effect Specials\)), and restores (?<n>\d+) HP to unit after combat/,
         ", and restores \\k<n> HP to unit after combat, and also, if foe's attack triggers foe's Special, \\k<reduces>",],
        [/by percentage = +(?<n>\d) - current Special cooldown count value, × difference between stats \(max difference between stats: 10\)/,
         'by percentage = difference between stats × \k<n> minus cooldown',],
        [/(?<x>[XYZ]) = (?<a>number of foes within #{THREE} × \d+), \+ (?<b>\d+); max: (?<n>\d+)% of unit's max HP/o, "\\k<x> = lesser of \\k<n>% of unit's max HP or \\k<a>, + \\k<b>"],
        [/reduces damage from foe's attacks by Y during combat \(when foe's attack triggers foe's Special, Y = (?<a>\d+); when foe's attack does not trigger foe's Special, Y = (?<b>\d+); (?<note>[^)]+)\)/,
         ->(m) { "reduces damage from foe's attacks by #{m[:b]} (#{m[:note]}) and reduces damage from foe's Specials by an additional #{m[:a].to_i - m[:b].to_i} during combat (#{m[:note]})" },],
        [/reduces damage by value = (?=number)/, "reduces damage from foe's attacks by "],
        [/Inflicts penalty on #{ALL_STATS} for (?<who>foes within #{THREE}) during combat = (?<n>\d) \+ number of combat instances on current turn × (?<m>\d) \(max (?<max>\d+); (?<note>[^)]+)\)/o,
         "For \\k<who>, inflicts penalty on foe's #{ALL_STATS} = number of combats this phase × \\k<m>, + \\k<n> (max \\k<max>) during combat (\\k<note>)",],
        [/After Special triggers, unit's next attack deals damage = total damage reduced \((?<note>[^)]+; min (?<n>\d+)% of unit's Res)\) and neutralizes foe's #{PIERCE} for that attack/o,
         "Unit's next attack after its Special deals damage = greater of damage reduced by that Special or \\k<n>% of unit's Res and ignores non-Special reductions",],
        [/if unit deals damage with follow-up attack, restores (?<n>\d+) HP to unit/, 'if unit deals damage with its follow-up attack, restores \k<n> HP to unit'],
        [/(?<if>If (?:[^.]+? and )?foe's attack triggers unit's Special), unit's next attack deals \+(?<n>\d+) damage/, "Unit's next attack after its Special deals damage = \\k<n>"],
        [/If (?<if>[^.]+?) and foe's attack triggers unit's Special, unit's next attack neutralizes #{PIERCE}/o,
         "If \\k<if>, unit's next attack after its Special ignores non-Special reductions",],
        [/when unit performs a follow-up attack, neutralizes #{PIERCE}/o, "unit's follow-up attacks neutralize foe's non-Special reductions"],
        [/Restores HP = half of damage dealt/, 'Restores HP = 50% of damage dealt'],
        [/on unit through unit's next action/, 'on unit through its next action'],
        [/grants (?<own>#{STATS})\+(?<n>\d+) and bonus to \k<own> during combat = (?<expr>current penalty on each of those stats × \d)/o,
         "grants \\k<own>+\\k<n> to unit and grants bonus to unit's \\k<own> = \\k<expr>",],
        [/when foe's attack triggers foe's Special, reduces Special damage by /, "reduces damage from foe's Specials by "],
        [/when foe's attack triggers foe's Special, reduces damage further by /, "reduces damage from foe's Specials by an additional "],
        [/when foe's attack triggers foe's Special, reduces damage from foe's attacks by (?<n>\d+) during (?:that ally's )?combat/, "reduces damage from foe's Specials by \\k<n> during combat"],
        [/(?<=, )as combat begins, deals damage to foe = X% of foe's Atk \(/, "deals damage to foe = X% of foe's Atk as combat begins ("],
        [/(?<!to )\b(?:both )?unit and foe cannot make a follow-up attack/, 'unit cannot make a follow-up attack and foe cannot make a follow-up attack'],
        [/reduces damage dealt to unit by X \((?<x>X = [^;]+); including from area-of-effect Specials\), and if foe is not armored or cavalry, reduces damage from foe's first attack by (?<n>\d+)% of X during combat \(/,
         "reduces damage from foe's attacks by X during combat (\\k<x>; including area-of-effect Specials). If foe is infantry or flying, " \
         "reduces damage from foe's first attack by \\k<n>% of X during combat (\\k<x>; ",],
        [/Unit can move to a space adjacent to an ally with (?<status>#{KEYWORD}) ?that is within (?<n>\d) spaces of unit/o,
         'Unit can move to a space within 1 space of an ally with \k<status> within \k<n> spaces of unit',],
        [/If (?<if>unit is within \d spaces of an ally), (?<rest>grants [^.]+?), and also, if unit's HP ≥ (?<hp>\d+)%, deals damage = X% of unit's Def when unit's attack triggers unit's Special; otherwise, restores HP = X% of unit's Def to unit when unit's attack triggers unit's Special \((?<x>X = [^;]+); [^)]+\)/,
         "If \\k<if>, \\k<rest>. If \\k<if>, and if unit's HP ≥ \\k<hp>% when Special triggers, deals damage = X% of unit's Def (\\k<x>). " \
         "If \\k<if>, and if unit's HP < \\k<hp>% when Special triggers, restores X% of unit's Def HP (\\k<x>)",],
        [/If Special is triggered during combat, inflicts (?<count>Special cooldown count\+1) and (?<status>#{KEYWORD}) ?on (?<to>target and foes within \d spaces of target) after combat/o,
         "After combat, if unit's Special triggered, inflicts \\k<count> on \\k<to> and inflicts \\k<status> on \\k<to>",],
        [/(?<=Rally Assist skill is used by unit, )(?<rest>[^.]+?), and afterward, once per turn, grants unit another action/,
         '\k<rest>. If a Rally Assist skill is used by unit, grants another action to unit (once per turn)',],
        [/Disables skills of all other foes and allies during combat, excluding unit and target/, 'Disables all ally skills during combat. Disables skills of all foes excluding foe in combat during combat'],
        [/Disables the following effects for both unit and target during combat:\s+defensive terrain effects, support effects, guaranteed follow-ups, effects that prevent follow-ups, effects that prevent counterattacks, and effects that change attack priority/,
         "Disables defensive terrain during combat. Disables support effects during combat. Neutralizes effects that guarantee unit's and foe's follow-up attacks during combat. " \
         "Neutralizes effects that prevent unit's and foe's follow-up attacks during combat. Neutralizes effects that prevent unit's and foe's counterattacks during combat. " \
         "Disables unit's and foe's skills that change attack priority during combat",],
        [/(?<talent>#{STATS} ?【Great Talent】 ?\+\d+ to unit) and (?=#{STATS} ?【Great Talent】)/o, '\k<talent> and grants '],
        [/Reduces damage from attacks during combat by percentage = (?<expr>[^.(]+)/, "Reduces damage from foe's attacks by percentage = \\k<expr> during combat"],
        [/and "calculate damage from staff like other weapons\." Restores (?<n>\d+) HP/, 'and disables foe\'s skills that "calculate damage from staff like other weapons". Restores \k<n> HP to unit'],
        [%r{(?<=Treats foe's )Def/Res stats(?= as if)}, 'Def/Res'],
        [%r{, enables unit to use ?(?<status>【Sing/Dance】)}, ', unit can use \k<status> with Canto'],
        [/unit after first Special trigger per combat/, "unit after unit's first Special"],
        [/(?<count>Grants Special cooldown count-X to unit) after the first time this Special triggers each combat (?<x>\([^)]+\)), and also, if this Special is triggered during combat, deals (?<n>\d) damage to (?<foes>foes within #{THREE}), (?<slow>inflicts Special cooldown count\+1) on those foes (?<note>\([^)]+\)), and restores Y HP to unit after combat/o,
         "\\k<count> after unit's first Special \\k<x>. After combat, if unit's Special triggered, deals \\k<n> damage to \\k<foes>, \\k<slow> on \\k<foes> \\k<note>, and restores Y HP to unit",],
        [/foe cannot trigger Specials during combat or area-of-effect Specials/, 'foe cannot trigger area-of-effect Specials and foe cannot trigger Specials during combat'],
        [/if unit deals damage to foe using a Special during combat, restores a percentage of unit's max HP = (?<n>\d+) \+ (?<expr>unit's max Special cooldown count value × \d+) \(max 100%/,
         "if unit deals damage to foe using a Special during combat, restores X% of unit's maximum HP (X = \\k<expr>, + \\k<n>; max 100",],
        [/boosts damage by percentage of unit's Atk = (?<expr>number of times foe has attacked during this combat × \d+, \+ \d+)/, "boosts damage by X% of unit's Atk (X = \\k<expr>)"],
        [/reduces foe's (?<stats>#{STATS}) during combat by (?=\d+% of unit's)/o, "inflicts penalty on foe's \\k<stats> = "],
        [/(?<!after combat, )inflicts status on (?<to>target and foes within \d spaces of target) preventing counterattacks/, 'inflicts status preventing counterattacks on \k<to>'],
        [/neutralizes (?<status>【Panic】) and penalties on unit's (?<stats>#{STATS}) that take effect/, "neutralizes \\k<status> and any penalties to unit's \\k<stats> that take effect"],
        [/, neutralizes "reduces damage by X%" effects from unit's and foe's non-Special skills (?<note>\([^)]*\)), (?<also>neutralizes effects that guarantee unit's and foe's follow-up attacks), and increases the Spd difference necessary for unit or foe to make a follow-up attack by (?<n>\d+)/,
         ", neutralizes \"reduces damage by X%\" effects from unit's non-Special skills \\k<note>, neutralizes #{PIERCE} \\k<note>, \\k<also>, " \
         'increases Spd difference necessary for unit to make a follow-up attack by \k<n>, and increases Spd difference necessary for foe to make a follow-up attack by \k<n>',],
        [/restores X HP to those allies as their combat begins (?<note>\([^)]*\)), and (?<wounds>reduces the effect of ?【Deep Wounds】 ?by 50%) during combat\. \(If target's Def > foe's Def, X = (?<a>\d+)% of target's max HP \+ difference between stats × (?<n>\d); otherwise, X = \k<a>% of target's max HP; max (?<max>\d+)% of [^)]+\)/,
         ->(m) { "restores X HP to unit up to #{m[:max]}% as unit's combat begins (X = #{harvest(m[:a], m[:n], 'ally')}) and #{m[:wounds]} during combat" },],
        [/restores X HP to unit as unit's combat begins \(triggers after effects that deal damage as combat begins\)/,
         ->(_) { "restores X HP to unit up to 40% as unit's combat begins (X = #{harvest(20, 4, 'unit')})" },],
      ].freeze

      # --- the amounts
      AMOUNTS = [
        [/treated as (?<n>\d+) starting in unit's second combat in player phase and enemy phase/,
         "if it is not unit's first combat initiated by unit or first combat initiated by foe that turn, value is treated as \\k<n>",],
        [/(?<count>number of ?【Bonus】 ?effects active on unit) × (?<n>\d) \(excluding stat bonuses; /, '\k<count>, excluding stat bonuses, × \k<n> ('],
        [/(?<=effects active on unit); (?=excluding stat bonuses)/, ', '],
        [/X = (?<n>\d) \+ (?<count>number of ?【Bonus】 ?effects active on foe); max (?<max>\d+); excludes stat bonuses/, 'X = \k<count>, excluding stat bonuses, + \k<n>; max \k<max>'],
        [/number of ?【Bonus】 ?effects active on unit, excluding stat bonuses \+ number of ?【Penalty】 ?effects active on foe, excluding stat penalties/,
         'number of Bonus effects active on unit and Penalty effects active on foe, excluding stat bonuses and stat penalties',],
        [/(?<count>number of foes on the map with the ?【Discord】 ?effect active) \(including target\) × (?<n>\d) \+/, '\k<count> × \k<n>, +'],
        [/(?<=number of )allies with (?=HP [≥≤] \d+%(?! within))/, 'allies on the map with '],
        [/number of foes within (?<n>\d) spaces of target with Bonuses or Penalties active on them, excluding target/, 'number of foes within \k<n> spaces of target with Bonuses or Penalties'],
        [/count-A (?<a>to unit before unit's first attack and grants Special cooldown count)-B (?<b>to unit before unit's first follow-up attack during combat) \(A = X \+ 1; max = [^;]+; B = X \+ 1 - (?<now>unit's Special cooldown count value at start of combat); min 0\)/,
         'count-Y \k<a>-Z \k<b> (Y = X + 1; Z = X + 1 - \k<now>; min 0)',],
        [/total number of ?【Penalty】 ?effects active on foe and any foe within (?<n>\d) spaces of foe, excluding/, 'number of Penalty effects active on target and foes within \k<n> spaces of target, excluding'],
        [/number of Engaged allies/, 'number of engaged allies'],
        [/number of allies with Atk ≥ (?<a>\d+) within (?<area>3 rows or 3 columns centered on unit) \+ the number of allies with Def ≥ (?<b>\d+) in the same area/,
         'number of allies within \k<area> with Atk ≥ \k<a> + number of allies within \k<area> with Def ≥ \k<b>',],
      ].freeze

      EFFECT_GRAMMAR = [
        [/\Areduces damage from attacks during combat and from area-of-effect Specials (?:\(excluding Røkkr area-of-effect Specials\) )?by percentage = difference between stats × (?<n>\d) minus cooldown\z/i,
         ->(m) { { 'type' => 'dodge', 'multiplier' => Values.parse("#{m[:n]} - current Special cooldown count value") } },],
        [/\Areduces the percentage of foe's non-Special "reduces? damage by X%" skills by (?<n>[YZ])%\z/i,
         ->(m) { { 'type' => 'pierce_damage_reduction', 'percent' => m[:n] } },],
        [/\Aunit's follow-up attacks neutralize foe's non-Special reductions\z/i,
         ->(_) { { 'type' => 'neutralize', 'what' => 'foe_non_special_damage_reduction', 'strikes' => 'follow_up' } },],
        [/\Aunit's next attack after its Special ignores non-Special reductions\z/i,
         ->(_) { { 'type' => 'next_attack_damage', 'value' => 0, 'ignores_reduction' => true } },],
        [/\Aprotects the action of (?<target>.+) from foe's skills that end it\z/i, ->(m) { { 'type' => 'protect_action', 'target' => Targets.parse(m[:target]) } }],
        [/\Adisables defensive terrain\z/i, ->(_) { { 'type' => 'disable_defensive_terrain' } }],
        [/\Adisables support effects\z/i, ->(_) { { 'type' => 'disable_support' } }],
        [/\Aneutralizes effects that prevent unit's and foe's (?<what>follow-up attacks|counterattacks)\z/i,
         ->(m) { { 'type' => 'neutralize', 'what' => m[:what] == 'counterattacks' ? 'counter_preventions' : 'follow_up_preventions' } },],
        [/\Adisables foe's skills that "calculate damage from staff like other weapons"\z/i, ->(_) { { 'type' => 'disable_staff_full_damage' } }],
        [%r{\Aunit can use (?<status>【Sing/Dance】) with Canto\z}i, ->(_) { { 'type' => 'canto_refresh' } }],
        [/\Agrants Special cooldown count-(?<n>\d|[XYZ]) to unit after unit's first Special\z/i,
         ->(m) { { 'type' => 'cooldown_count', **Effects.signed('-', m[:n]), 'target' => { 'who' => 'unit' }, 'after' => 'first_special' } },],
        [/\Afoe cannot trigger area-of-effect Specials\z/i, ->(_) { { 'type' => 'prevent_area_special', 'who' => 'foe' } }],
        [/\Arestores (?<n>[XYZ])% of unit's (?<stat>Atk|Spd|Def|Res) HP\z/i,
         ->(m) { { 'type' => 'heal', 'value' => Values.parse("#{m[:n]}% of unit's #{m[:stat]}"), 'target' => { 'who' => 'unit' } } },],
        [/\Arestores (?<n>[XYZ])% of unit's maximum HP\z/i,
         ->(m) { { 'type' => 'heal', 'value' => Values.parse("#{m[:n]}% of unit's max HP"), 'target' => { 'who' => 'unit' } } },],
        [/\Aneutralizes all 【Bonus】 effects \(excluding stat bonuses\) on (?<target>.+)\z/i,
         ->(m) { { 'type' => 'neutralize', 'what' => 'bonus_effects', 'statuses_only' => true, 'target' => Targets.parse(m[:target]) } },],
        [/\Agrants the 【Bonus】 effects of the foe with the most Bonus effects to (?<target>.+)\z/i,
         ->(m) { { 'type' => 'copy_bonuses', 'from' => 'foe_with_most', 'target' => Targets.parse(m[:target]) } },],
        [/\Ainflicts the 【Penalty】 effects of unit on (?<target>.+)\z/i,
         ->(m) { { 'type' => 'copy_penalties', 'from' => 'unit', 'target' => Targets.parse(m[:target]) } },],
        [/\Aunit can move to a space within (?<n>\d) space of an ally with ?(?<status>#{KEYWORD}) ?within (?<ally>\d) spaces of unit\z/io,
         lambda { |m|
           { 'type' => 'warp', 'within' => m[:n].to_i, 'ally_within' => m[:ally].to_i, 'status' => Vocabulary.keyword(m[:status]) }
         },],
      ].freeze

      CONDITION_GRAMMAR = [
        [/\Ait is not unit's first combat initiated by unit or first combat initiated by foe that turn\z/,
         ->(_) { { 'type' => 'first_combat_of_turn', 'negated' => true } },],
        [/\Aunit's Special triggered on the current turn\z/, ->(_) { { 'type' => 'special_triggered_this_turn', 'who' => 'unit' } }],
        [/\Aunit's area-of-effect Special triggered\z/, ->(_) { { 'type' => 'area_special_triggered', 'who' => 'unit' } }],
        [/\Afoe can counter\z/, ->(_) { { 'type' => 'can_counter', 'who' => 'foe' } }],
        [/\Athere is an ally within (?<n>\d) rows and \k<n> columns centered on unit\z/, ->(m) { { 'type' => 'near_ally', 'who' => 'unit', 'square' => m[:n].to_i } }],
        [/\Aunit is within (?<n>\d) spaces of an ally with the (?<status>"[^"]+") effect active\z/,
         ->(m) { { 'type' => 'near_ally', 'who' => 'unit', 'within' => m[:n].to_i, 'status' => Quoted.parse(m[:status])['effect'] } },],
        [/\A(?<status>"[^"]+") is active on unit\z/, ->(m) { { 'type' => 'status_active', 'who' => 'unit', 'status' => Quoted.parse(m[:status])['effect'] } }],
        [/\Aunit is adjacent to a (?<kind>magic|dragon|beast|staff) ally\z/, ->(m) { { 'type' => 'near_ally', 'who' => 'unit', 'within' => 1, 'kinds' => [m[:kind]] } }],
        [/\Aunit is within (?<n>\d) spaces of an? (?<kind>magic|dragon|beast|staff) ally\z/,
         ->(m) { { 'type' => 'near_ally', 'who' => 'unit', 'within' => m[:n].to_i, 'kinds' => [m[:kind]] } },],
        [/\Aunit deals damage with its follow-up attack\z/, ->(_) { { 'type' => 'deals_damage', 'who' => 'unit', 'strikes' => 'follow_up' } }],
        [/\Athe skill owner's HP = (?<n>\d+)% at start of combat\z/,
         ->(m) { { 'type' => 'hp_percent', 'who' => 'owner', 'op' => '=', 'value' => m[:n].to_i, 'at' => 'start_of_combat' } },],
        [/\Athere is not only one ally with the highest HP among (?<allies>allies within \d spaces of unit who have already acted)\z/,
         ->(m) { { 'type' => 'target_exists', 'target' => Targets.parse("the one ally with the highest HP among #{m[:allies]}"), 'negated' => true } },],
      ].freeze

      TARGET_GRAMMAR = [
        [/\Athe skill owner\z/, ->(_) { { 'who' => 'owner' } }],
        [/\Athe one ally with the highest HP among allies within (?<n>\d) spaces of unit who have already acted with Range = (?<range>\d)\z/,
         ->(m) { { 'who' => 'allies', 'within' => m[:n].to_i, 'acted' => true, 'highest' => ['hp'], 'only_one' => true, 'range' => m[:range].to_i } },],
        [/\Athe one ally with the highest (?<stat>Atk|Spd|Def|Res)\z/,
         ->(m) { { 'who' => 'allies', 'map' => true, 'highest' => Vocabulary.stats(m[:stat]), 'only_one' => true } },],
        [/\A(?<moves>#{TargetNames::MOVES}) allies within (?<n>\d) spaces of unit\z/o,
         ->(m) { { 'who' => 'allies', 'within' => m[:n].to_i, 'move' => TargetNames.move_types(m[:moves]) } },],
        [/\Aallies on the map with max HP < unit's max HP\z/,
         ->(_) { { 'who' => 'allies', 'map' => true, 'filter' => { 'stat' => 'hp', 'op' => '<', 'max_hp' => true } } },],
        [/\Aallies on the map with HP (?<op>[≤≥]) (?<n>\d+)%\z/, ->(m) { { 'who' => 'allies', 'map' => true, 'hp' => { 'op' => m[:op], 'value' => m[:n].to_i } } }],
        [/\Aclosest foes(?: within (?<n>\d) spaces of unit)? and foes within (?<m>\d) spaces of those foes with (?<stat>\w+) < unit's \w+\z/,
         ->(m) { { 'who' => 'nearest_foes', 'within' => m[:n]&.to_i, 'splash' => m[:m].to_i, 'filter' => { 'stat' => Vocabulary.stats(m[:stat]).first, 'op' => '<' } }.compact },],
        [/\Anearest foes within (?<n>\d) spaces of unit and foes within (?<m>\d) spaces of those foes with a Savior skill\z/,
         ->(m) { { 'who' => 'nearest_foes', 'within' => m[:n].to_i, 'splash' => m[:m].to_i, 'savior_skill' => true } },],
        [/\Athe foes with the lowest (?<stat>\w+) of each Range among closest foes and foes within (?<m>\d) spaces of those foes\z/,
         ->(m) { { 'who' => 'nearest_foes', 'splash' => m[:m].to_i, 'lowest' => Vocabulary.stats(m[:stat]), 'by_range' => true } },],
        [/\Aunit and allies within (?<n>\d) spaces of unit or in a support-partner pair\z/,
         ->(m) { { 'who' => 'allies', 'include' => 'unit', 'within' => m[:n].to_i, 'or' => { 'support_pair' => true } } },],
        [/\Aallies within (?<n>\d) spaces of unit with the (?<status>"[^"]+") effect active\z/,
         ->(m) { { 'who' => 'allies', 'within' => m[:n].to_i, 'status' => Quoted.parse(m[:status])['effect'] } },],
        [/\Afoes in cardinal directions of unit with HP < unit's max HP\z/,
         ->(_) { { 'who' => 'foes', 'cardinal' => true, 'filter' => { 'stat' => 'hp', 'op' => '<', 'than' => 'max_hp' } } },],
        [/\Afoes within 3 rows or 3 columns centered on unit with Res < unit's Res\z/,
         ->(_) { { 'who' => 'foes', 'rows' => 3, 'columns' => 3, 'filter' => { 'stat' => 'res', 'op' => '<' } } },],
        [/\Afoes within 3 rows or 3 columns centered on unit with ≥ (?<n>\d) Bonus effects\z/,
         ->(m) { { 'who' => 'foes', 'rows' => 3, 'columns' => 3, 'bonus_effects' => m[:n].to_i } },],
        [/\Athe foe with the most Bonus effects\z/, ->(_) { { 'who' => 'foes', 'map' => true, 'most_bonus_effects' => true } }],
        [/\Afoes that trigger Canto within (?<n>\d) spaces of unit\z/, ->(m) { { 'who' => 'foes', 'canto_within' => m[:n].to_i } }],
        [/\Afoes within (?<n>\d) spaces of target with Bonuses or Penalties\z/,
         ->(m) { { 'who' => 'foes', 'within' => m[:n].to_i, 'of' => 'target', 'status' => %w[Bonus Penalty] } },],
      ].freeze

      TERMS = [
        [/\Aally's Def advantage\z/, ->(_) { { 'difference' => 'def', 'min' => 0, 'of' => 'ally' } }],
        [/\Aally's max Special cooldown count value\z/, ->(_) { { 'max_cooldown' => 'ally' } }],
        [/\Anumber of combats this phase\z/, ->(_) { { 'combats' => 'phase' } }],
        [/\Anumber of times foe has attacked during this combat\z/, ->(_) { { 'strikes' => 'foe' } }],
        [/\Adamage reduced by that Special\z/, ->(_) { { 'damage_reduced' => 'special' } }],
        [/\Agreater of damage reduced by that Special or (?<n>\d+)% of unit's Res\z/,
         ->(m) { { 'greatest' => [{ 'damage_reduced' => 'special' }, Formula.parse("#{m[:n]}% of unit's Res")] } },],
        [/\Athe skill owner's HP at start of combat\z/, ->(_) { { 'stat' => 'hp', 'of' => 'owner', 'at' => 'start_of_combat' } }],
        [/\Anumber of Bonus effects active on (?<area>unit and allies within \d spaces of unit), excluding stat bonuses\z/,
         ->(m) { Formula.among({ 'statuses' => 'bonus' }, m[:area]) },],
      ].freeze

      # `Boosts damage by 20% of foe's Atk when Special triggers. If in combat against a dragon ..., boosts damage by 40% instead of 20%`
      INSTEAD = /(?<boost>Boosts damage by )(?<a>\d+)%(?<of> of foe's Atk)(?<when> when Special triggers)?\.(?<gap>\s+)If in combat against a dragon foe or beast foe, boosts damage by (?<b>\d+)% instead of \k<a>%/

      # `Grants Atk/Spd/Def/Res+4 and "reduces damage from foe's attacks by X%" (...) to allies within 2 spaces of unit`: X is
      # about the unit which has the skill
      SHARED_GUARD = /Grants (?<stats>#{STATS}\+\d+) and "(?<guard>reduces damage from foe's attacks by X%)" \(if unit's HP = 100% at start of combat, X = unit's HP value at start of combat; if not, X = 50% of unit's HP value at start of combat; max (?<max>\d+); (?<note>[^)]+)\) to (?<who>allies within \d spaces of unit) during their combat, and also, if the damage reduction effect of this skill is triggered, deals (?<n>\d) damage to unit after combat \([^)]*\)/o

      # `if ≥ 1 inflicts Atk/Def-X × 2 on foe (max 12); if ≥ 3, ...`: X is counted in each one
      BY_COUNT = /(?<if>If [^.]+?), grants (?<stats>#{STATS}\+\d+) to unit during combat, and the following effects occur during combat based on the value of X \(X = total (?<count>number of ?【Bonus】 ?effects active on unit and allies within \d spaces of unit, excluding stat bonuses)\): if ≥ 1 inflicts (?<down>#{STATS})-X × (?<n>\d) on foe \((?<max>max \d+)\); (?<rest>[^.]+)/o

      # `the following effects to unit during combat: Atk/Spd/Def/Res+X (...); on turn 3 onward, ...; on turn 4 onward, ...`
      BY_TURN = /(?<if>At start of combat, if unit's HP ≥ 25%), grants (?<stats>#{STATS}\+\d+) and the following effects to unit during combat:\s+#{ALL_STATS}\+X \(X = turn number × (?<n>\d), max (?<max>\d+)\); on turn 3 onward, (?<third>unit deals \+Y damage \([^)]+\)); on turn 4 onward, if (?<fast>unit initiates combat and unit's Res ≥ foe's Res\+\d), unit attacks twice \([^)]*\)/o

      TO_ALL = /Grants the following effects to (?<allies>allies within #{THREE}), and if unit's HP ≥ 25% at start of combat, to unit: when that unit or ally's Special triggers during combat, (?<pierce>reduces the percentage of foe's non-Special "reduce damage by X%" skills) by percentage = that unit or ally's max Special cooldown count value × (?<n>\d+), \+ (?<m>\d+) \((?<max>max \d+)%; (?<note>[^)]+)\), and also, if that unit or ally's max Special cooldown count value ≥ 3 and their attack can trigger their Special, grants Special cooldown count-1 to that unit or ally before their first attack during combat/o

      ONE_ALLY = /If unit initiates combat, unit's Special triggered, and unit survives, grants one of the following two effects after combat \(once per turn\): if there is only (?<who>one ally with the highest HP among allies within \d spaces of unit who have already acted), grants another action to that ally \([^)]*\), and also, if that ally's or their Pair Up cohort's Range = 2, inflicts (?<slow>"[^"]+") on that ally or that Pair Up cohort through their next action; otherwise, grants (?<status>#{KEYWORD}) ?to unit/o

      # what the methods of this module write again
      SENTENCES = {
        INSTEAD => :instead,
        SHARED_GUARD => :shared_guard,
        BY_COUNT => :by_count,
        BY_TURN => :by_turn,
        TO_ALL => :to_all,
        ONE_ALLY => :one_ally,
      }.freeze

      module_function

      def normalize(text)
        text = SENTENCES.reduce(text) do |result, (pattern, wording)|
          result.gsub(pattern) { public_send(wording, ::Regexp.last_match) }
        end
        [CONDITIONS, GROUPS, EFFECTS, AMOUNTS].reduce(text) { |result, wordings| Phrasings.rewrite(result, wordings) }
      end

      def harvest(percent, times, who)
        "#{percent}% of #{who}'s max HP + #{who}'s Def advantage × #{times}"
      end

      # the second one is added to the first one
      def instead(match)
        more = match[:b].to_i - match[:a].to_i
        "#{match[:boost]}#{match[:a]}%#{match[:of]}#{match[:when]}.#{match[:gap]}If in combat against a dragon foe or beast foe, " \
          "boosts damage by #{more}%#{match[:of]}"
      end

      def shared_guard(match)
        owner = "the skill owner's HP"
        "For #{match[:who]}, grants #{match[:stats]} to ally and #{match[:guard]} during combat (if #{owner} = 100% at start of combat, " \
          "X = #{owner} at start of combat; otherwise, X = 50% of #{owner} at start of combat; max #{match[:max]}; #{match[:note]}). " \
          "For #{match[:who]}, if foe attacked, deals #{match[:n]} damage to the skill owner after combat"
      end

      def by_count(match)
        count = match[:count].gsub(/ ?【Bonus】 ?/, ' Bonus ')
        steps = match[:rest].split(/; (?=if ≥)/).map do |step|
          step.sub(/\Aif ≥ (?<n>\d), /, "#{match[:if]}, and if #{count} ≥ \\k<n>, ").sub(/(?= \(excluding area[^)]*\)\z)|(?<!\))\z/, ' during combat')
        end
        ["#{match[:if]}, grants #{match[:stats]} to unit and inflicts penalty on foe's #{match[:down]} = #{count}, × #{match[:n]} (#{match[:max]}) during combat", *steps].join('. ')
      end

      def by_turn(match)
        ready = "【Time's Gate】 is active on unit, or if there are 1 or more target and foes within 2 spaces of target with 【Time's Grip】 active"
        ["#{match[:if]}, grants #{match[:stats]} to unit and grants #{ALL_STATS}+X to unit during combat (if #{ready}, X = #{match[:max]}; " \
         "otherwise, X = turn number × #{match[:n]}; max #{match[:max]})",
         "#{match[:if]}, and if it is turn 3 onward, or if #{ready}, #{match[:third]} during combat",
         "#{match[:if]}, and if it is turn 4 onward, or if #{ready}, and if #{match[:fast]}, unit attacks twice during combat",].join('. ')
      end

      def to_all(match)
        [["For #{match[:allies]}", "ally's", 'ally'], ["At start of combat, if unit's HP ≥ 25%", "unit's", 'unit']].flat_map do |start, own, who|
          special = who == 'unit' ? "When Special triggers, if unit's HP ≥ 25% at start of combat" : "#{start}, when #{own} Special triggers"
          ["#{special}, #{match[:pierce]} by percentage = #{own} max Special cooldown count value × #{match[:n]}, + #{match[:m]} (#{match[:max]}) during combat (#{match[:note]})",
           "#{start}, #{'and ' if who == 'unit'}if #{own} max Special cooldown count value ≥ 3 and #{own} attack can trigger #{own} Special, " \
           "grants Special cooldown count-1 to #{who} before #{own} first attack during combat",]
        end.join('. ')
      end

      # what depends on the actions already taken comes before the new action
      def one_ally(match)
        start = "After combat, if unit initiates combat, and if unit's Special triggered"
        ["#{start}, and if there is not only #{match[:who]}, grants #{match[:status]} to unit (once per turn)",
         "#{start}, grants another action to the #{match[:who]} (once per turn)",
         "#{start}, inflicts #{match[:slow]} on the #{match[:who]} with Range = 2 through their next actions (once per turn)",].join('. ')
      end
    end
  end
end
