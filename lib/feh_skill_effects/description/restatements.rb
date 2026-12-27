# frozen_string_literal: true

module FehSkillEffects
  module Description
    # The wordings of book 7, written like those of the later books. They are read before `Rewordings`.
    module Restatements
      STATS = Vocabulary::STATS
      KEYWORD = Vocabulary::KEYWORD
      ALL_STATS = 'Atk/Spd/Def/Res'
      THREE = '3 rows or 3 columns centered on unit'
      BONDED = Rewordings::BONDED

      # --- moments and conditions
      CONDITIONS = [
        [/, and also, if unit is inflicted with any #{STATS} penalty, (?=grants bonus)/o, ', and '],
        [/(?<=before combat \()maximum penalty of -(?<n>\d+)\)/, 'max \k<n>, min 0)'],
        [/(?<=, and also, if )at start of combat, (?=unit's)/, ''],
        [/if (?<a>unit's HP ≤ \d+%) and unit initiates combat or if (?<b>foe's HP = 100%) and unit initiates combat, /,
         'if unit initiates combat, and if \k<a> or \k<b>, ',],
        [/(?<=if number of spaces from )unit's (?=start position to end position ≥ \d or unit's HP)/, ''],
        [/(?<=, and )if (?=if )/, ''],
        [/(?<=, )but also, (?=if unit initiates combat, foe can)/, 'and also, '],
        [/If unit initiates combat and if (?=unit's Spd ≥ foe's Spd\+\d+ or)/, 'If unit initiates combat, and if '],
        [/unit's Spd is ≥/, "unit's Spd ≥"],
        [/if a dragon or beast ally is deployed, /, 'if there are 1 or more dragon and beast allies on the map, '],
        [/If dragon or beast ally is on your team \(excluding unit\), (?<heal>restores \d+ HP to unit) at start of turn and after combat/,
         'At start of turn, if there are 1 or more dragon and beast allies on the map, \k<heal>. ' \
         'If there are 1 or more dragon and beast allies on the map, \k<heal> after combat',],
        [/(?<=, and also, )if an ally is in a cardinal direction of unit, /, 'if number of allies in cardinal directions of unit ≥ 1, '],
        [/, and also, if foe has bonuses, (?=grants bonus to unit's Def and inflicts penalty on foe's Def)/, ', and '],
        [/(?<=, and also, if )any 【Bonus】 or 【Penalty】 is active on foe, neutralizes "(?<charge>Special cooldown charge -X)" effects on unit and (?<other>effects that prevent [^.]+)/,
         '【Bonus】 is active on foe or 【Penalty】 is active on foe, neutralizes effects that inflict "\k<charge>" on unit and \k<other>',],
        [/(?<=, and also, if foe's attack can trigger foe's Special), foe's Special cooldown count ≤ (?<n>\d), and foe's Def < unit's Def, /,
         ", and if foe's Special cooldown count ≤ \\k<n>, and if foe's Def < unit's Def, ",],
        [/If unit's HP ≥ 25% at start of combat, unit's Res ≥ (?<than>foe's Res\+\d) during combat, and foe's attack can trigger foe's Special, (?<foe>inflicts [^.]+?) and (?<own>grants Special cooldown count-1 to unit) before foe's first attack/,
         "At start of combat, if unit's HP ≥ 25%, and if unit's Res ≥ \\k<than>, and if foe's attack can trigger foe's Special, " \
         "\\k<foe> before foe's first attack during combat and \\k<own> before foe's first attack during combat",],
        [/If unit's Special triggers during combat initiated by unit, /, "If unit initiates combat and unit's Special triggered, "],
        [/At the start of combat, if unit's Special is ready/, "If unit's Special is ready"],
        [/if in combat against a beast foe, or a cavalry or flying foe with Range = 2, /, 'if foe is beast, or cavalry or flying with Range = 2, '],
        [/If unit initiates combat against a non-dragon(?:,| or) non-beast,? infantry foe and unit's Spd ≥ foe's Spd\+20, grants (?<what>"effective[^"]+") to unit during combat\.(?<gap>\s+)Otherwise, if unit initiates combat and (?=unit's Spd ≥ foe's Spd\+5, grants \k<what>)/,
         "If unit initiates combat, and if unit's Spd ≥ foe's Spd+20, grants \\k<what> to unit during combat.\\k<gap>" \
         'If unit initiates combat, and if foe is armored, cavalry, flying, dragon, or beast, and if ',],
        [/(?<=unit initiates combat) and unit's (?=Spd ≥ foe's Spd\+\d+, grants "effective)/, ", and if unit's "],
        [/(?<=, and if )(?<a>foe's attack can trigger foe's Special) and if (?<b>foe's Special cooldown count ≤ \d) and if /, '\k<a>, and if \k<b>, and if '],
        [/if unit's Spd ≥ (?<than>foe's Spd), when unit deals damage to foe/, "if unit's Spd ≥ \\k<than>, and if unit deals damage to foe"],
        [/If (?<hp>unit's HP ≥ 25%) at start of turn, grants the following effect to unit at start of turn, or if \k<hp> at start of combat, grants the following effect to unit after combat: if (?<max>unit's Special cooldown count is at its maximum value), (?<a>[^;]+); if \k<max> - 1, (?<b>[^.;]+)\./,
         'At start of turn, if \k<hp>, and if \k<max>, \k<a>. At start of turn, if \k<hp>, and if \k<max> - 1, \k<b>. ' \
         'After combat, if \k<hp> at start of combat, and if \k<max>, \k<a>. After combat, if \k<hp> at start of combat, and if \k<max> - 1, \k<b>.',],
        [/(?<all>At start of combat, if unit's HP ≥ 25%), (?<stats>grants [^.]+?) during combat, and also, if unit initiates combat, unit is within (?<n>\d) spaces of support partner, or 【Penalty】 ?is active on foe, grants the following effects to unit during combat based on how many of those 3 conditions apply:\s+if ≥ 2, unit attacks twice; if = 3, (?<deal>[^.(]+) (?<note>\([^)]*\))/,
         '\k<all>, \k<stats> during combat. \k<all>, and if at least 2 of the 3 conditions apply: unit initiates combat; unit is within \k<n> spaces of support partner; 【Penalty】 is active on foe, ' \
         'unit attacks twice during combat. \k<all>, and if at least 3 of the 3 conditions apply: unit initiates combat; unit is within \k<n> spaces of support partner; 【Penalty】 is active on foe, ' \
         '\k<deal> during combat \k<note>',],
      ].freeze

      # --- the units concerned
      GROUPS = [
        [/grants (?<stats>#{STATS}\+\d+) to allies within (?<n>\d) spaces for 1 turn and (?<status>#{KEYWORD}) ?to infantry allies within \d spaces/o,
         'grants \k<stats> to allies within \k<n> spaces of unit for 1 turn and grants \k<status> to infantry allies within \k<n> spaces of unit for 1 turn',],
        [/If unit is within (?<n>\d) spaces of an ally and that ally's (?<hp>HP ≤ \d+%), unit can move to a space adjacent to that ally/,
         'Unit can move to a space within 1 space of an ally with \k<hp> within \k<n> spaces of unit',],
        [/If an ally's (?<hp>HP ≤ \d+%), unit can move to a space within (?<n>\d) spaces of that ally/, 'Unit can move to a space within \k<n> spaces of any ally with \k<hp>'],
        [/If unit is within (?<n>\d) spaces of support partner, unit can move to a space within (?<m>\d) spaces of that ally/,
         "Unit can move to a space within \\k<m> spaces of unit's support partner within \\k<n> spaces of unit",],
        [/For unit, support partner, and any allies with an active 【Bonded】 ?effect, when Special triggers, neutralizes (?<what>[^.(]+?) during combat (?<note>\([^)]*\))/,
         "When Special triggers, neutralizes \\k<what> during combat \\k<note>. For support partner and allies with #{BONDED}, when ally's Special triggers, neutralizes \\k<what> during combat \\k<note>",],
        [/if unit is within (?<n>\d) spaces of any allies from a different title than unit, grants (?<a>#{KEYWORD}) ?and ?(?<b>#{KEYWORD}) ?to unit and all allies within \d spaces of unit, and also, if unit or any of those allies has their Special cooldown count at its maximum value, grants Special cooldown count-1 to them/o,
         'if unit is within \k<n> spaces of an ally from a different title than unit, grants \k<a> and \k<b> to unit and allies within \k<n> spaces of unit and ' \
         'grants Special cooldown count-1 to unit and allies within \k<n> spaces of unit with Special cooldown count at its maximum value',],
        [/If unit is within (?<n>\d) spaces of any allies, grants (?<stats>#{STATS}\+\d+) to those allies during combat/o,
         'For allies within \k<n> spaces of unit, grants \k<stats> to ally during combat',],
        [/Grants (?<stats>#{STATS}\+\d+) to infantry and flying allies within (?<n>\d) spaces of unit during combat, and also, if those allies' Spd > foe's Spd, neutralizes effects that prevent those allies' follow-up attacks during combat/o,
         "For infantry and flying allies within \\k<n> spaces of unit, grants \\k<stats> to ally during combat, and also, if ally's Spd > foe's Spd, " \
         "neutralizes effects that prevent ally's follow-up attacks during combat",],
        [/If adjacent infantry allies use (?<weapons>[^.]+?), grants (?<stats>#{STATS}\+\d+) to those allies and calculates their damage using the lower of foe's Def or Res during combat/o,
         "For infantry allies within 1 space of unit, if ally uses \\k<weapons>, grants \\k<stats> to ally and calculates damage using the lower of foe's Def or Res during combat",],
        [/Grants (?<stats>#{STATS}\+\d+) to allies within (?<n>\d) spaces during combat against (?<weapons>sword[^.]+?) foes/o,
         'For allies within \k<n> spaces of unit, if foe uses \k<weapons>, grants \k<stats> to ally during combat',],
        [/(?<=dragonstone, or beast) damage(?=, grants)/, ''],
        [/neutralizes their foe's bonuses to (?<stats>#{STATS}) (?<note>\(from[^)]*\)), and reduces damage from attacks by (?<n>\d+)% \(excluding area- ?of-effect Specials\) during their combat/o,
         "neutralizes foe's bonuses to \\k<stats> \\k<note>, and reduces damage from foe's attacks by \\k<n>% (excluding area-of-effect Specials) during combat",],
        [/neutralizes bonuses to foe's (?<stats>#{STATS}) during combat/o, "neutralizes foe's bonuses to \\k<stats> during combat"],
        [/restores (?<n>\d+) HP to ally that has been dealt the most damage\. \(Excludes unit\.\)/, 'restores \k<n> HP to the ally that has been dealt the most damage'],
        [/inflicts (?<stats>#{STATS}-\d+) on foes on the enemy team with the highest (?<best>\w+\+\w+) total and foes within (?<n>\d) spaces of those foes/o,
         'inflicts \k<stats> on foes with the highest \k<best> total and foes within \k<n> spaces of those foes',],
        [/if any foes in cardinal directions of unit have Res < unit's Res, inflicts (?<stats>#{STATS}-\d+) and (?<status>#{KEYWORD}) ?on those foes through their next actions/o,
         "inflicts \\k<stats> and \\k<status> on foes in cardinal directions with Res < unit's Res through their next actions",],
        [/deals (?<n>\d+) damage to and inflicts (?<status>#{KEYWORD}) ?on (?<who>target and foes within \d spaces of target)/o,
         'deals \k<n> damage to \k<who> and inflicts \k<status> on \k<who>',],
        [/neutralizes any 【Penalty】 that takes effect on unit or allies within (?<n>\d) spaces of unit at this time/, 'neutralizes any 【Penalty】 on unit and allies within \k<n> spaces of unit'],
        [/grants (?<stats>#{STATS}\+\d+), (?<a>#{KEYWORD}), and ?(?<b>#{KEYWORD}) ?to unit and ally with the highest (?<stat>\w+) \(excluding unit\) for 1 turn/o,
         'grants \k<stats>, \k<a>, and \k<b> to unit for 1 turn and grants \k<stats>, \k<a>, and \k<b> to ally with the highest \k<stat> for 1 turn',],
        [/After combat, if unit's Special triggered, grants (?<stats>#{STATS}\+\d+) to unit and all allies for 1 turn, and unit and all allies can move 1 extra space \([^)]*\)/o,
         "After combat, if unit's Special triggered, grants \\k<stats> and \"unit can move 1 extra space\" to unit and all allies for 1 turn (bonus granted to allies even if unit's HP reaches 0)",],
        [/, inflicts (?<status>#{KEYWORD}) ?on foe, and also, if foe's attack can trigger foe's Special, and if foe's Special cooldown count ≤ 1, and if foe's Def < unit's Def, inflicts Special cooldown count\+1 on foe/o,
         ", inflicts \\k<status> on foe. At start of enemy phase, inflicts Special cooldown count+1 on foes within #{THREE} with Def < unit's Def and cooldown ≤ 1 of a Special their attacks trigger",],
        [/(?<=For allies in cardinal directions of unit, )grants (?<stats>#{STATS}\+\d+) to ally during their combat and restores (?<n>\d+) HP to ally after their combat/o,
         'grants \k<stats> to ally during combat and restores \k<n> HP to ally after combat',],
        [/deals (?<n>\d+) damage to foe as their combat begins \([^)]*\) and (?<rest>inflicts #{STATS}-\d+ on foe) during their combat/o,
         'deals \k<n> damage to foe as combat begins and \k<rest> during combat',],
        [/Adjacent infantry allies gain: "If foe initiates combat, grants (?<stats>#{STATS}\+\d+) during combat and Special cooldown charge \+1 per attack\. \(Only highest value applied\. Does not stack\.\)"/o,
         'For infantry allies within 1 space of unit, if foe initiates combat, grants \k<stats> to ally and grants Special cooldown charge +1 to ally per attack during combat ' \
         '(only highest value applied; does not stack)',],
        [/If unit is within (?<n>\d) spaces of any allies, grants (?<stats>#{STATS}\+\d+) and the following effect to unit and those allies during combat: "If unit's HP ≥ (?<hp>\d+)% and foe would reduce unit's HP to 0, unit survives with 1 HP\. \(Once per combat\.[^"]*"/o,
         "If unit is within \\k<n> spaces of an ally, grants \\k<stats> to unit during combat. If unit is within \\k<n> spaces of an ally, if unit's HP ≥ \\k<hp>% and foe would reduce unit's HP to 0, " \
         "unit survives with 1 HP (once per combat). For allies within \\k<n> spaces of unit, grants \\k<stats> to ally during combat. For allies within \\k<n> spaces of unit, if ally's HP ≥ \\k<hp>% and foe " \
         "would reduce ally's HP to 0, ally survives with 1 HP (once per combat)",],
        [/inflicts (?<count>Special cooldown count\+1) on foe \(cannot exceed foe's maximum Special cooldown count\) before foe's first attack/, "inflicts \\k<count> on foe before foe's first attack"],
        [/inflicts (?<count>Special cooldown count\+1) on foe \(cannot exceed foe's maximum Special cooldown\)/, 'inflicts \k<count> on foe'],
        [/grants any 【Bonus】 ?effects active on unit \(including stat bonuses; excluding "unit can move 1 extra space" and ?【Pathfinder】\) to (?<who>allies within \d spaces of unit)/,
         'grants the 【Bonus】 effects of unit (including stat bonuses, without movement) to \k<who>',],
      ].freeze

      # --- the effects
      EFFECTS = [
        [/(?<=, and also, )if unit deals damage to foe using a Special, restores HP = (?<n>\d+)% of damage dealt \(excluding area-of-effect Specials\)/,
         'when Special triggers, restores HP = \k<n>% of damage dealt',],
        [/After unit's Special triggers, grants Special cooldown count-1 to unit \(once per turn\)/, "Grants Special cooldown count-1 to unit after unit's first Special (once per turn)"],
        [/reduces damage from foe's attacks during combat by (?<n>\d+)% of unit's Def (?<note>\([^)]*\))/, "reduces damage from foe's attacks by \\k<n>% of unit's Def during combat \\k<note>"],
        [/Reduces damage from foe's next attack by (?<a>\d+)%, and unit's next attack deals damage = (?<b>\d+)% of unit's Spd\. \(Resets at end of combat\.\)/,
         "Reduces damage from foe's next attack after unit's Special by \\k<a>%. Unit's next attack after its own Special deals +\\k<b>% of unit's Spd damage.",],
        [/inflicts Special cooldown charge -1 per attack on foe and (?<stats>#{STATS}-\d+) on foe during combat/o, 'inflicts \k<stats> on foe and inflicts Special cooldown charge -1 on foe per attack during combat'],
        [/inflicts (?<stats>#{STATS}-\d+) and Special cooldown charge -1 on foe per attack/o, 'inflicts \k<stats> on foe, inflicts Special cooldown charge -1 on foe per attack'],
        [/grants Special cooldown charge \+1 per attack to unit/, 'grants Special cooldown charge +1 to unit per attack'],
        [/grants (?<stats>#{STATS}\+\d+) and Special cooldown charge \+1 to unit per attack/o, 'grants \k<stats> to unit and grants Special cooldown charge +1 to unit per attack'],
        [/(?<if>At start of combat, if unit's HP [≥=] \d+%, )?(?<grants>grants [^.]+?),? but (?:after combat, )?if unit attacked, (?<hurt>deals \d+ damage to unit)(?: after combat)?(?=\.)/i,
         ->(m) { "#{m[:if]}#{m[:grants]}. After combat, #{"#{m[:if][/if [^,]+/]} at start of combat, and " if m[:if]}if unit attacked, #{m[:hurt]}" },],
        [/inflicts Def-5 on foe during combat, and grants bonus to unit's Def and inflicts penalty on foe's Def during combat = current bonus on foe's Def/,
         "inflicts Def-5 on foe during combat, and grants bonus to unit's Def = current bonus on foe's Def and inflicts penalty on foe's Def = current bonus on foe's Def during combat",],
        [%r{grants bonus to unit's Atk = X and Spd/Def/Res = 50% of X \((?<x>X = [^)]+)\)}, "grants bonus to unit's Atk = X and grants bonus to unit's Spd/Def/Res = 50% of X (\\k<x>)"],
        [/deals damage = X% of unit's Spd \((?<x>X = [^)]+)\) during combat \(Excluding area-of-effect Specials; max (?<n>\d+)%\.\)/, "deals damage = X% of unit's Spd (\\k<x>, max \\k<n>; excluding area-of-effect Specials) during combat"],
        [/if foe does not have a Special skill, penalty = 3\)/, 'if foe does not have a Special skill, X = 3)'],
        [/and reduces damage dealt to unit by (?<n>\d+) when foe's attack triggers unit's Special \(excluding Miracle\) during combat/, "and reduces damage by \\k<n> more with unit's damage-reducing Special during combat"],
        [/unit makes guaranteed follow-up/, 'unit makes a guaranteed follow-up'],
        [/foe can make a follow-up attack before unit can counterattack/, "foe can make a follow-up attack before unit's next attack"],
        [/, and also reduces damage from foe's first attack by 40% and unit's next attack deals damage equal to total damage reduced \((?<note>[^)]*)\)/,
         ", reduces damage from foe's first attack by 40% during combat, and unit's next attack deals damage = total damage reduced from foe's first attack (\\k<note>; resets at end of combat) during combat",],
        [/, and if unit's Special triggers \(excluding area-of-effect Specials\), disables non-Special effects that "reduce damage by X%" and prevents foe's Specials that are triggered by unit's attack/,
         ", when Special triggers, neutralizes \"reduces damage by X%\" effects from foe's non-Special skills and prevents foe's Specials that are triggered by unit's attack",],
        [%r{(?<=grants Atk/Spd/Def/Res\+5) (?=during combat, grants bonus)}, ' to unit '],
        [/if unit deals damage to foe using a Special \(excluding area-of-effect Specials\), reduces damage from foe's next attack by (?<n>\d+)% \(once per combat; resets at end of combat[^)]*\)/,
         "reduces damage from foe's next attack after unit's Special by \\k<n>% (once per combat)",],
        [/ and unit triggers the (?<names>[^.]+?) Special during combat, calculates that attack's damage using the lower of foe's Def or Res/, ", when \\k<names> triggers, calculates damage using the lower of foe's Def or Res"],
        [/inflicts -6 on the highest and second highest stat values between Atk, Spd, Def, and Res for each ally within (?<n>\d) spaces through their next actions/,
         'inflicts -6 on the two highest stats of each ally within \k<n> spaces of unit through their next actions',],
        [/reduces the effect of foe's non-Special "(?<what>reduces? damage by X%)" skills by percentage = (?<x>[XYZ]) × (?<n>\d) during combat/, "reduces the percentage of foe's non-Special \"\\k<what>\" skills by percentage = \\k<x> × \\k<n> during combat"],
        [/Boosts damage by (?=X% of unit's Spd when Special triggers)/i, 'boosts Special damage by '],
        [/during combat\. \(Does not affect damage dealt by Specials that trigger before combat\.\)/, 'during combat (excluding area-of-effect Specials).'],
        [/during combat\. \(Only highest value applied; does not stack\.\)/i, 'during combat (only highest value applied; does not stack).'],
        [/ \(subtract 15 from Atk when comparing\)/, ''],
        [/(?<=reduces damage from )(?<what>area-of-effect Specials \([^)]*\)|attacks during combat) by percentage = difference between stats × 3 \(max 30%\)(?=[^(]*(?:\([^)]*\)[^(]*)*?\(Damage-reduction effects above are considered non-Special)/,
         '\k<what> by percentage = difference between stats × 3 (max 30; considered a non-Special effect)',],
        [/ \(Damage-reduction effects above are considered non-Special effects, so skills like Deadeye still apply\.\)/, ''],
        [/This skill treated as a Rally Assist skill\./, '(This skill is treated as a Rally Assist skill.)'],
        [/Grants the following effects to unit and target ally for 1 turn: from turn 1 on, grants (?<stats>#{STATS}\+X) (?<x>\([^)]*\)), enables (?<canto>【Canto \(\d\)】), and grants (?<move>"unit can move 1 extra space) \([^)]*\)"; from turn 2 on, grants ?(?<a>#{KEYWORD}) ?and ?(?<b>#{KEYWORD}); and from turn 3 on, grants ?(?<c>#{KEYWORD}) ?and ?(?<d>#{KEYWORD})\. Grants another action to unit\. \([^)]*\)/o,
         'Grants \k<stats> to unit and target ally for 1 turn \k<x>. Grants \k<canto> and \k<move>" to unit and target ally for 1 turn (once per turn). ' \
         'If it is turn 2 onward, grants \k<a> and \k<b> to unit and target ally for 1 turn (once per turn). If it is turn 3 onward, grants \k<c> and \k<d> to unit and target ally for 1 turn (once per turn). ' \
         'Grants another action to unit (once per turn).',],
        [/, and also restores (?=\d+ HP to unit after combat)/, ', and restores '],
        [/(?<=third and fourth strikes\)) (?=If )/, '. '],
        [/neutralizes effects that inflict (?<charge>"Special cooldown charge -X") on unit and (?=effects that prevent unit's follow-up attacks)/, 'neutralizes effects that inflict \k<charge> on unit and neutralizes '],
        [/neutralizes effects that prevent unit's follow-up attacks during combat and effects that inflict/, "neutralizes effects that prevent unit's follow-up attacks and neutralizes effects that inflict"],
        [%r{(?<=, and also) reduces foe's (?<stats>Atk/Def) during combat by X% of unit's Spd at start of combat \(X = 5 × number of unit's max HP and Atk/Spd/Def/Res stats that are no more than 5 higher than foe's corresponding stats at start of combat, \+10\)},
         ", inflicts penalty on foe's \\k<stats> during combat = X% of unit's Spd at start of combat (X = number of unit's stats ≤ foe's stats+5 × 5, + 10)",],
        [/reduces foe's (?<stats>#{STATS}) by (?<n>\d+)% of foe's Atk at start of combat, -(?<m>\d+) (?<limits>\([^)]*\))/o,
         "inflicts penalty on foe's \\k<stats> = \\k<n>% of foe's Atk at start of combat, - \\k<m> \\k<limits>",],
        [/(?<n>\d+)% of foe's Atk at start of combat - 8 (?=\()/, "\\k<n>% of foe's Atk at start of combat, - 8 "],
        [/Disables foe's skills that (?<a>"calculate damage using the lower of foe's Def or Res") and (?<b>"calculate damage from staff like other weapons)\."/,
         "Disables foe's skills that \\k<a> during combat. Disables foe's skills that \\k<b>\" during combat.",],
        [/restores X% of unit's max HP to unit \(/, "restores X% of unit's maximum HP ("],
        [/Boosts damage by 25% of unit's Atk\.(?<gap>\s+)If in combat against a dragon foe or beast foe, boosts damage by 50% instead of 25%/,
         "Boosts damage by 25% of unit's Atk.\\k<gap>If in combat against a dragon foe or beast foe, boosts damage by 25% of unit's Atk",],
        [/After Special triggers, unit's next attack deals damage = total damage reduced \([^)]*\)(?! and)/, "Unit's next attack after its Special deals damage = damage reduced by that Special"],
        [/Calculates each stat bonus and penalty independently/, 'Calculates each stat bonus independently'],
        [/If unit's HP ≥ 25%, when (?<names>[^.]+?) triggers, calculates/i, "If unit's HP ≥ 25%, when Special triggers, if unit's Special is \\k<names>, calculates"],
      ].freeze

      # --- the amounts
      AMOUNTS = [
        [/highest respective #{STATS} bonuses among (?<who>unit and allies within \d spaces) ×/o, 'highest bonus on each stat among \k<who> of unit ×'],
        [/ = (?<expr>12 - foe's max Special cooldown count value × 2) \(min 4; if foe does not have a Special skill, (?:penalty|bonus) = 4\)/,
         ' = X (X = \k<expr>; min 4; if foe does not have a Special skill, X = 4)',],
        [/= number of turns × /, '= turn number × '],
        [/3 \+ number of allies who have already acted × 3 \(max value of 9\)/, 'number of allies who have already acted at least once on the current turn × 3, + 3 (max 9)'],
        [/(?<=spaces of unit) \+(?=6\))/, ', + '],
        [/number of (?<who>allies) with (?<hp>HP ≥ 50%) within (?<n>\d) spaces of unit/, 'number of \k<who> within \k<n> spaces of unit with \k<hp>'],
        [/(?<n>\d) × number of (?<who>allies within \d spaces of unit) whose Atk at start of combat ≥ unit's Atk-4/, "number of \\k<who> with Atk ≥ unit's Atk-4 × \\k<n>"],
        [/5 \+ the greater of unit's current bonus or foe's current bonus on each stat/, "greater of unit's and foe's bonuses on each stat, + 5"],
        [/number of Bonus effects active on unit and Penalty effects active on foe \(excluding stat bonuses and stat penalties\) ×/,
         'number of Bonus effects active on unit and Penalty effects active on foe, excluding stat bonuses and stat penalties, ×',],
        [/number of Bonus effects active on unit \(excluding stat bonuses\) - unit's Special cooldown count value at start of combat/,
         "number of Bonus effects active on unit, excluding stat bonuses, - unit's Special cooldown count value at start of combat",],
        [/difference between stats × 6 \(max 60%\) for this unit's first combat in player phase and enemy phase and percentage = difference between stats × 4 \(max 40%\) for this unit's second combat or later/,
         "difference between stats × X (if it is unit's first combat initiated by unit or first combat initiated by foe that turn, X = 6; otherwise, X = 4)",],
      ].freeze

      EFFECT_GRAMMAR = [
        [/\Aunit can move to a space within (?<n>\d) spaces? of an ally with HP (?<op>[≤≥]) (?<hp>\d+)% within (?<ally>\d) spaces of unit\z/i,
         lambda { |m|
           { 'type' => 'warp', 'within' => m[:n].to_i, 'ally_within' => m[:ally].to_i, 'ally_hp' => { 'op' => m[:op], 'value' => m[:hp].to_i } }
         },],
        [/\Aunit can move to a space within (?<n>\d) spaces? of any ally with HP (?<op>[≤≥]) (?<hp>\d+)%\z/i,
         ->(m) { { 'type' => 'warp', 'within' => m[:n].to_i, 'ally_hp' => { 'op' => m[:op], 'value' => m[:hp].to_i } } },],
        [/\Aunit can move to a space within (?<n>\d) spaces of unit's support partner within (?<ally>\d) spaces of unit\z/i,
         ->(m) { { 'type' => 'warp', 'within' => m[:n].to_i, 'of' => 'support_partner', 'ally_within' => m[:ally].to_i } },],
        [/\Aunit can move to a space adjacent to any infantry, armored, or cavalry ally within (?<ally>\d) spaces\z/i,
         ->(m) { { 'type' => 'warp', 'within' => 1, 'ally_within' => m[:ally].to_i, 'move' => %w[infantry armored cavalry] } },],
        [/\Agrants the 【Bonus】 effects of unit \(including stat bonuses, without movement\) to (?<target>.+)\z/i,
         ->(m) { { 'type' => 'copy_bonuses', 'from' => 'unit', 'with_stats' => true, 'without' => ['Mobility increased', 'Pathfinder'], 'target' => Targets.parse(m[:target]) } },],
        [/\Ainflicts -(?<n>\d) on the two highest stats of each ally within (?<within>\d) spaces of unit\z/i,
         lambda { |m|
           { 'type' => 'inflict_highest', 'value' => -m[:n].to_i, 'count' => 2, 'atk_handicap' => 15, 'target' => { 'who' => 'allies', 'within' => m[:within].to_i } }
         },],
        [/\Areduces damage from foe's next attack after unit's Special by (?<n>\d+)%\z/i,
         ->(m) { { 'type' => 'damage_reduction', 'percent' => m[:n].to_i, 'from' => "foe's next attack", 'strikes' => 'next', 'after' => 'own_special' } },],
        [/\Aunit's next attack after its own Special deals \+(?<n>\d+% of unit's (?:Atk|Spd|Def|Res)) damage\z/i,
         ->(m) { { 'type' => 'next_attack_damage', 'value' => Values.parse(m[:n]), 'after' => 'own_special' } },],
        [/\Adeals (?<x>[XYZ]) damage to unit\z/i, ->(m) { { 'type' => 'fixed_damage', 'value' => m[:x], 'target' => { 'who' => 'unit' } } }],
        [/\Areduces damage by (?<n>\d+) more with unit's damage-reducing Special\z/i, ->(m) { { 'type' => 'special_block', 'value' => m[:n].to_i } }],
        [/\Areduces the percentage of foe's non-Special "reduces? damage by X%" skills by percentage = (?<expr>[XYZ] × \d)\z/i,
         ->(m) { { 'type' => 'pierce_damage_reduction', 'percent' => Values.parse(m[:expr]) } },],
        [/\A(?:unit or )?ally survives with 1 HP\z/, ->(_) { { 'type' => 'survive' } }],
      ].freeze

      CONDITION_GRAMMAR = [
        [/\Ano effect neutralizes penalties to foe's (?<stat>Atk|Spd|Def|Res)\z/,
         ->(m) { { 'type' => 'penalties_neutralized', 'who' => 'foe', 'stats' => Vocabulary.stats(m[:stat]), 'negated' => true } },],
        [/\A(?<who>unit|foe)'s Special cooldown count (?<op>[≤≥=]) (?<n>\d)\z/, ->(m) { { 'type' => 'cooldown', 'who' => m[:who], 'op' => m[:op], 'value' => m[:n].to_i } }],
        [/\Anumber of spaces from start position to end position of whoever initiated combat ≥ (?<n>\d)\z/,
         ->(m) { { 'type' => 'spaces_moved', 'who' => 'initiator', 'op' => '≥', 'value' => m[:n].to_i } },],
        [/\Aa stat penalty is active on any foe within (?<n>\d) spaces of target\z/,
         ->(m) { { 'type' => 'target_exists', 'target' => { 'who' => 'foes', 'within' => m[:n].to_i, 'of' => 'foe', 'stat_penalties' => true } } },],
        [/\Athe (?<first>first|second or subsequent) times? Special triggers during the current combat\z/,
         ->(m) { { 'type' => 'first_special', 'who' => 'unit', 'negated' => m[:first] != 'first' || nil }.compact },],
        [/\Aunit's HP ≥ (?<n>\d+)% and foe would reduce unit's HP to 0\z/,
         ->(m) { { 'all' => [{ 'type' => 'hp_percent', 'who' => 'unit', 'op' => '≥', 'value' => m[:n].to_i }, { 'type' => 'would_die', 'who' => 'unit' }] } },],
        [/\Aally's HP ≥ (?<n>\d+)% and foe would reduce ally's HP to 0\z/,
         ->(m) { { 'all' => [{ 'type' => 'hp_percent', 'who' => 'ally', 'op' => '≥', 'value' => m[:n].to_i }, { 'type' => 'would_die', 'who' => 'ally' }] } },],
        [/\Aunit's Special is (?<names>[A-Z][^.]+)\z/, ->(m) { { 'type' => 'special_named', 'who' => 'unit', 'names' => m[:names].split(/, or |, | or /) } }],
        [/\Aunit is within (?<n>\d) spaces of an ally from a different title than unit\z/,
         ->(m) { { 'type' => 'near_ally', 'who' => 'unit', 'within' => m[:n].to_i, 'different_title' => true } },],
        [/\Athe total value of unit's bonuses = 0\z/,
         ->(_) { { 'type' => 'count_compare', 'expr' => 'total bonuses on unit', 'formula' => { 'total' => 'bonus', 'of' => ['unit'] }, 'op' => '=', 'value' => 0 } },],
        [/\Afoe is beast, or cavalry or flying with Range = 2\z/,
         lambda { |_|
           { 'any' => [{ 'type' => 'foe_kind', 'kinds' => ['beast'] },
                       { 'all' => [{ 'type' => 'foe_kind', 'kinds' => %w[cavalry flying] }, { 'type' => 'range', 'who' => 'foe', 'range' => 2 }] },] }
         },],
        [/\Aat least (?<n>\d) of the 3 conditions apply: unit initiates combat; unit is within (?<within>\d) spaces of support partner; 【Penalty】 is active on foe\z/,
         lambda { |m|
           items = [{ 'type' => 'initiates', 'who' => 'unit' }, { 'type' => 'near_support', 'within' => m[:within].to_i },
                    { 'type' => 'status_active', 'who' => 'foe', 'status' => 'Penalty' },]
           m[:n] == '3' ? { 'all' => items } : { 'any' => items.combination(2).map { |pair| { 'all' => pair } } }
         },],
      ].freeze

      TARGET_GRAMMAR = [
        [/\Athe ally that has been dealt the most damage\z/, ->(_) { { 'who' => 'allies', 'map' => true, 'most_damaged' => true } }],
        [/\Aallies within (?<n>\d) spaces of unit with HP (?<op>[≤≥]) (?<hp>\d+)%\z/,
         ->(m) { { 'who' => 'allies', 'within' => m[:n].to_i, 'hp' => { 'op' => m[:op], 'value' => m[:hp].to_i } } },],
        [/\Aallies within (?<n>\d) spaces of unit with (?<stat>Atk|Spd|Def|Res) (?<op>[≤≥]) unit's \k<stat>-(?<minus>\d+)\z/,
         ->(m) { { 'who' => 'allies', 'within' => m[:n].to_i, 'filter' => { 'stat' => Vocabulary.stats(m[:stat]).first, 'op' => m[:op], 'plus' => -m[:minus].to_i } } },],
        [/\Afoes within 3 rows or 3 columns centered on unit with Def < unit's Def and cooldown ≤ (?<n>\d) of a Special their attacks trigger\z/,
         lambda { |m|
           { 'who' => 'foes', 'rows' => 3, 'columns' => 3, 'filter' => { 'stat' => 'def', 'op' => '<' }, 'attack_special' => true, 'cooldown_up_to' => m[:n].to_i }
         },],
        [/\A(?<move>infantry|armored|cavalry|flying) allies within 1 space of unit\z/, ->(m) { { 'who' => 'allies', 'within' => 1, 'move' => m[:move] } }],
        [/\Afoes with the highest (?<stats>\w+\+\w+) total and foes within (?<n>\d) spaces of those foes\z/,
         ->(m) { { 'who' => 'foes', 'map' => true, 'highest' => m[:stats].split('+').map { |stat| Vocabulary.stats(stat).first }, 'splash' => m[:n].to_i } },],
      ].freeze

      TERMS = [
        [/\Aunit's level\z/, ->(_) { { 'level' => 'unit' } }],
        [/\Anumber of unit's stats ≤ foe's stats\+(?<n>\d)\z/, ->(m) { { 'stats_reached' => %w[hp atk spd def res], 'plus' => m[:n].to_i } }],
        [/\Agreater of unit's and foe's bonuses on each stat\z/, ->(_) { { 'greatest' => %w[unit foe].map { |who| { 'each' => 'bonus', 'of' => who } } } }],
      ].freeze

      TABLES = [CONDITIONS, GROUPS, EFFECTS, AMOUNTS].freeze

      # `the following effects will occur based on the value of unit's Res minus foe's Res: if ≥ 1, ...; if ≥ 4, ...`
      TIERS = /(?:\A|,? )(?:and )?(?:also,? )?(?<extra>if (?:(?!and also)[^.:])+?, )?(?:grants )?the following effects?(?: will occur| to unit)* based on (?:the )?(?<what>[^:.]+): (?<tiers>[^.]+)(?:\.|\z)/
      # what each tier has in common: `At start of combat, if unit's HP ≥ 25%, `
      COMMON = /\A(?:At start of (?:turn|combat), )?(?:if (?:[^,.]+?), )?/i
      # `; and if ≥ 2 allies, `, `if at its maximum value - 1, `
      TIER = /(?:\A|[;,] )(?:and )?(?=if (?:[≥=≤] ?-?\d|at its maximum))/
      TIER_IF = /\Aif (?:(?<op>[≥=≤]) (?<n>-?\d+)(?: and ≤ (?<upto>\d+))?(?<unit>%| allies| ally| spaces| space)?|(?<max>at its maximum value(?: - 1)?))(?<more>[^"]*?), (?<effects>(?:also )?(?:unit |foe |neutralizes|grants|inflicts|reduces|neutralizes|when |deals).*)\z/m

      module_function

      def normalize(text)
        tiers(TABLES.reduce(text) { |result, table| Phrasings.rewrite(result, table) })
      end

      # One sentence for each tier, with the conditions of the whole.
      def tiers(text)
        match = TIERS.match(text)
        return text unless match

        head, sentence = last_sentence(match.pre_match)
        common = sentence.empty? ? '' : "#{sentence}, "[COMMON].sub(/(?<!, )\z/, '')
        parts = match[:tiers].split(TIER).reject(&:empty?).map { |part| tier(part.strip, common, match) }
        return text unless parts.all?

        parts.unshift(sentence) unless common.start_with?(sentence)
        "#{head}#{parts.join('. ')}.#{match.post_match}"
      end

      # What is before the sentence which introduces the tiers, and the start of this sentence.
      def last_sentence(text)
        return ["#{text.rstrip} ", ''] if text.match?(/\.\s*\z/)

        at = text.rindex(/[.)]\s+(?=[A-Z])|\n\s*(?=\S)/)
        start = at ? at + text[at..][/\A[.)]?\s+/].size : 0
        [text[0...start], text[start..]]
      end

      def tier(part, common, match)
        part = TIER_IF.match(part)
        reached = part && in_combat(reached(match[:what], part), common)
        return unless reached

        # the conditions already there: `At start of combat, if unit's HP ≥ 25%, and `
        first = [match[:extra], "if #{reached}, "].compact.join('and ')
        whole = "#{common}#{'and ' if common.match?(/\bif /i)}#{first}".delete_suffix(', ')
        effects = part[:effects].delete_prefix('also ')
        effects += ' during combat' unless effects.include?('during combat') || common.start_with?('At start of turn')
        "#{whole.sub(/\A./, &:upcase)}#{others(part[:more])}, #{effects}"
          .sub(', when unit deals damage to foe during combat, ', ', and if unit deals damage to foe, ')
      end

      # `At start of combat, if unit's HP ≥ 25%, ...`: only this first condition is about the start of combat
      def in_combat(condition, common)
        return condition unless condition && common.start_with?('At start of combat')

        condition.gsub(/(?<=foe's )(?:Atk|Spd|Def|Res)(?:[+-]\d+)?/, '\0 in combat')
      end

      # The other conditions of a tier.
      def others(more)
        more.gsub(/\A,? (?:and (?:either )?(?!if )|(?=[a-z]+'s ))/, ', and if ')
            .gsub(', and unit has', ', and if unit has')
            .gsub(/, (?=if )/, ', and ')
      end

      # What a tier compares: the pattern of `based on <what>`, then the condition.
      REACHED = [
        [/\A(?:value of )?unit's (?<stat>\w+) minus foe's \k<stat>\z/,
         ->(m, op, n) { "unit's #{m[:stat]} #{op} foe's #{m[:stat]}#{format('%+d', n) unless n.to_i.zero?}" },],
        [/\A(?:number of (?:allies|foes) within \d spaces of (?:unit|target)|number of movement types among allies on the map|total bonuses on unit \+ total penalties on foe)\z/,
         ->(m, op, n) { "#{m[0]} #{op} #{n}" },],
        [/\Anumber of allies within \d spaces\z/, ->(m, op, n) { "#{m[0]} of unit #{op} #{n}" }],
        [/\Athat number of spaces\z/,
         ->(_, op, n) { "number of spaces from start position to end position of whoever initiated combat #{op} #{n}" },],
        [/\A(?<who>unit|foe)'s HP(?: at start of combat)?\z/, ->(m, op, n) { "#{m[:who]}'s HP #{op} #{n}%" }],
      ].freeze

      def reached(what, part)
        return "unit's Special cooldown count is #{part[:max]}" if what == "value of unit's Special cooldown count"
        return [['≥', part[:n]], ['≤', part[:upto]]].map { |op, n| compared(what, op, n) }.join(' and ') if part[:upto]

        compared(what, part[:op], part[:n])
      end

      def compared(what, operator, number)
        pattern, write = REACHED.find { |known, _| known.match?(what) }
        write&.call(pattern.match(what), operator, number)
      end
    end
  end
end
