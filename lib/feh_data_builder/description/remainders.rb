# frozen_string_literal: true

module FehDataBuilder
  module Description
    # The turns of phrase found in one or two skills only: enemy seals, lower tiers, old seals, Emblem effects.
    #
    # Read before the other wordings: most are changed here into what the other skills say.
    module Remainders
      STATS = Vocabulary::STATS
      KEYWORD = Vocabulary::KEYWORD
      SPENT = 'once per turn on player phase and enemy phase'
      COLOR = '(?:red|blue|green|colorless)'

      WORDINGS = [
        # lists which have a scope in the middle
        [/(?<=on foe during combat) and (?=Special cooldown charge -1 on foe per attack)/, ' and inflicts '],
        [/(?<gives>(?:grants|inflicts) #{STATS}[+-]\d+(?: (?:to unit|on foe))?) during combat and also (?<more>neutralizes (?:[^.()]|\([^()]*\))+?)(?: during combat)?(?=\.(?:\s|\z))/o,
         '\k<gives> during combat, and also, \k<more> during combat',],
        [/(?<=, and also, neutralizes )penalties to unit's (?<up>#{STATS}) and bonuses to foe's (?<down>#{STATS})/o,
         "penalties to unit's \\k<up> and neutralizes foe's bonuses to \\k<down>",],
        [/(?<=to unit during combat) and, (?=when Special triggers, deals)/, ', and also, '],
        [/(?<=to unit during combat), and also (?<more>grants bonus to unit's Atk) during combat = highest Atk bonus from among (?<allies>allies within \d spaces)/,
         ', and \k<more> = highest total Atk bonuses among \k<allies> during combat',],
        [/(?<gives>grants (?<stats>#{STATS})\+\d+) and bonus to \k<stats> during combat = current penalty on each of unit's stats × 2\. \((?<note>[^()]+)\) Calculates each stat bonus independently/o,
         "\\k<gives> to unit and grants bonus to unit's \\k<stats> = current penalty on each of unit's stats × 2 during combat",],
        [/grants Special cooldown charge \+1 and deals \+(?<n>\d+) damage per unit's attack, including when dealing damage with a Special triggered before combat/,
         "grants Special cooldown charge +1 to unit per unit's attack and unit deals +\\k<n> damage (including when dealing damage with a Special triggered before combat) during combat",],
        [/grants (?<stats>#{STATS}\+\d+) to unit and to that ally during combat/o,
         'grants \k<stats> to unit during combat. For support partner within 2 spaces, grants \k<stats> to ally during combat',],
        # after combat
        [/deals (?<n>\d+) damage to and inflicts (?<status>#{KEYWORD}) ?on target(?=\.)/o, 'deals \k<n> damage to target and inflicts \k<status> on target'],
        [/inflicts status on foe preventing counterattacks/, 'inflicts status preventing counterattacks on foe'],
        [/(?<=if unit attacked, )inflicts status on foe restricting movement to 1 space/, 'inflicts "restricts movement to 1 space" on foe'],
        [/After combat, if unit attacked, (?<foe>inflicts #{STATS}-\d+ on foe through its next action)\. Grants unit (?<stats>#{STATS}\+\d+) for 1 turn/o,
         'After combat, if unit attacked, \k<foe>. After combat, if unit attacked, grants \k<stats> to unit for 1 turn',],
        [/After combat, if unit attacked, (?<gives>inflicts #{STATS}-\d+ on) infantry foe/o, 'After combat, if unit attacked, and if foe is infantry, \k<gives> foe'],
        [/(?<=After combat, if unit's Special triggered, )(?<gives>grants #{STATS}\+\d+ to unit and all allies for 1 turn), and unit and all allies can move (?<n>\d) extra space\. \((?<note>[^.]+\. [^.]+)\. Bonus granted[^()]+\)/o,
         "\\k<gives>. After combat, if unit's Special triggered, grants \"unit can move \\k<n> extra space\" to unit and all allies for 1 turn. (\\k<note>. Bonus granted to allies even if unit's HP reaches 0.)",],
        # the foes and allies concerned
        [/In combat against a (?<color>#{COLOR}) (?<weapon>\w+) foe, /o, 'If foe is \k<color>, and if foe uses \k<weapon>, '],
        [/If unit initiates combat against a foe that can counter, /i, 'if unit initiates combat, and if foe can counter, '],
        [/(?<=\. )Unit and foe cannot counterattack\./, 'Unit cannot counterattack. Foe cannot counterattack.'],
        [/\AMagic foes cannot counterattack/, 'If foe uses magic, foe cannot counterattack'],
        [/\AMagic and dragon foes cannot counterattack/, 'If foe uses magic or dragonstone, foe cannot counterattack'],
        [/\ANeutralizes (?<move>armored|cavalry) foes' bonuses/, "If foe is \\k<move>, neutralizes foe's bonuses"],
        [/(?<=if )a foe is within 3 columns or 3 rows/, 'any foe is within 3 rows or 3 columns'],
        [/(?<=any foes within 1) space of those foes/, ' spaces of those foes'],
        [/At start of enemy phase, if there is only one ally with the highest (?<stat>\w+) among allies closest to foes, grants ?(?<status>#{KEYWORD}) ?to that ally/o,
         'At start of enemy phase, grants \k<status> to the one ally with the highest \k<stat> among allies closest to foes',],
        [/During unit's first combat in player phase or enemy phase, (?=inflicts)/, "If it is unit's first combat initiated by unit or first combat initiated by foe that turn, "],
        [/If unit or ally initiates combat against a foe within (?<n>\d) spaces of unit, inflicts (?<stats>#{STATS}-\d+) on that foe during combat/o,
         'For foes within \\k<n> spaces of unit, if foe does not initiate combat, inflicts \\k<stats> on foe during combat',],
        [/Grants (?<stats>#{STATS}\+\d+) to (?<who>[a-z, ]+ allies within \d spaces) during combat, and if foe initiates combat against those allies, grants (?<charge>Special cooldown charge \+1) per attack to those allies/o,
         lambda { |m|
           weapons, within = m[:who].split(' allies ')
           "Grants #{m[:stats]} to #{m[:who]} during combat. For allies #{within} who use #{slashes(weapons)}, if foe initiates combat, grants #{m[:charge]} to ally per attack during combat"
         },],
        [/If adjacent infantry allies use (?<weapons>[a-z, ]+?), calculates their damage using the lower of foe's Def or Res/,
         ->(m) { "For adjacent infantry allies who use #{slashes(m[:weapons])}, calculates damage using the lower of foe's Def or Res" },],
        [/both unit's and foe's HP ≥ (?<n>\d+)%/, "unit's HP ≥ \\k<n>% and foe's HP ≥ \\k<n>%"],
        [/(?<=if )unit's or foe's HP < 100%/, "unit's HP < 100% or foe's HP < 100%"],
        [/, and if unit is also within (?<n>\d) spaces of support partner/, ', and also, if unit is within \k<n> spaces of support partner'],
        [/If (?<allies>cavalry allies within \d spaces use sword, lance, or axe) and (?<who>unit|foe) initiates combat/, 'If \k<who> initiates combat, and if \k<allies>'],
        [/a bonus granted by a skill like Rally or Hone is not active on foe/, 'foe has no stat bonuses'],
        [/if unit is adjacent to any allies that are not beast or dragon allies, grants (?<stats>#{STATS}\+\d+) to unit and those allies/o,
         'if unit is within 1 spaces of an ally other than a beast or dragon ally, grants \k<stats> to unit and grants \k<stats> to allies within 1 space other than beast or dragon allies',],
        [/(?<=【Warp Bubble】 to unit )for one turn/, 'for 1 turn'],
        [/when unit deals damage \(even 0 damage\) to foe/, 'when unit deals damage to foe'],
        # Specials
        [/Restores HP = (?<n>\d+)% of damage dealt when Special triggers/, 'When Special triggers, restores HP = \k<n>% of damage dealt'],
        [/When a Special triggers before combat, if foe's HP = 100%, deals \+(?<n>\d+) damage before combat/, "If foe's HP = 100%, unit deals +\\k<n> damage when area-of-effect Special triggers"],
        [/deals \+(?<n>\d+) damage when Special triggers before combat/, 'unit deals +\\k<n> damage when area-of-effect Special triggers'],
        [/If this Special is triggered during combat, (?<hurt>deals \d damage to (?<foes>foes within 3 rows or 3 columns centered on unit)), (?<count>inflicts Special cooldown count\+1) (?<max>\([^()]+\)) on those foes, and (?<heal>restores X HP to unit) after combat/,
         "After combat, if unit's Special triggered, \\k<hurt>, \\k<count> on \\k<foes> \\k<max>, and \\k<heal>",],
        [/(?<lead>If foe's attack triggers unit's Special) and Special has the (?<reduce>"reduces damage by X%" effect), Special triggers twice\. (?<note>\(.+?\)) Each Special trigger is calculated as a separate activation/,
         "Unit's damage-reducing Special triggers twice, then reduces damage by 0. \\k<note>",],
        [/If unit is on a team with their support partner, when unit's or unit's support partner's Special triggers (?<note>\([^()]+\)), (?<effect>neutralizes "reduces damage by X%" effects from foe's non-Special skills)\./,
         "When Special triggers, if unit is on a team with unit's support partner, \\k<effect> \\k<note>. When Special triggers, for support partner on the map, \\k<effect> \\k<note>.",],
        [/If unit's HP > 1, foe would reduce unit's HP to 0, and both following conditions apply, unit survives with 1 HP:\s+- Unit's or foe's Special is ready, or unit's or foe's Special triggered before or during this combat\.\s+- Unit initiates combat or foe's Range = 2\. \(Once per map\. (?<note>[^()]+?)\.?\)\.?/,
         "If unit's or foe's Special is ready or triggered before or during this combat, and if unit initiates combat or foe's Range = 2, and if unit's HP > 1 and foe would reduce unit's HP to 0, unit survives with 1 HP (once per map; \\k<note>)",],
        [/(?<=Special cooldown count value × 10 during combat), but if (?=unit receives consecutive attacks)/, ', and also, if '],
        [/Grants another action to unit\. \(Additional action and effects other than stat bonuses granted once per turn only\. (?<rule>[^()]+)\)/, 'Grants another action to unit (once per turn). \k<rule>'],
        # order of the attacks
        [/unit makes a guaranteed follow-up attack before foe can make a follow-up attack/, "unit makes a guaranteed follow-up attack and unit can make a follow-up attack before foe's next attack"],
        [/If foe with Range = 2 initiates combat and foe can make a follow-up attack, foe makes a follow-up attack before unit can counterattack/,
         "If foe initiates combat, and if foe's Range = 2, foe can make a follow-up attack before unit can counterattack",],
        [/Disables unit's skills that change attack priority\. At start of combat, if (?<hp>unit's HP (?:=|≥) \d+%), disables foe's skills that change attack priority/,
         "Disables unit's own skills that change attack priority. At start of combat, if \\k<hp>, disables unit's and foe's skills that change attack priority",],
        # start of turn
        [/Grants (?<what>#{STATS})\+2\+X to ally Mythic Heroes during combat in turns 1 through (?<n>\d) \(X = turn number\)\. \(Excludes unit\.\)/o,
         "For Mythic Hero allies on the map, if the skill owner's team has ≤ 3 Mythic Heroes, and if it is turn \\k<n> or earlier, grants \\k<what>+X to ally during combat (X = turn number + 2).",],
        [/On odd-numbered turns, after foes' start-of-turn skills trigger, for the closest foes in cardinal directions of unit, if unit's Res ≥ foe's Res\+X \(X = distance from unit to foe × 3\), that foe's action ends immediately/,
         "After start-of-turn effects trigger on enemy phase, if it is an odd-numbered turn, ends the action of closest foes in cardinal directions with Res ≤ unit's Res - distance × 3 immediately",],
        [%r{if foes within 3 columns centered on unit have Res ≤ unit's Res-3, inflicts -(?<n>\d) on the highest of those foes' Atk/Spd/Def/Res through their next actions\. \(When calculating highest stat, treats Atk as -15\. [^()]+\)},
         "inflicts -\\k<n> on the highest stat (Atk-15) of foes within 3 columns centered on unit with Res ≤ unit's Res-3 through their next actions",],
        [/3 or more allies are within 2 spaces of unit/, 'number of allies within 2 spaces of unit ≥ 3'],
        [/all infantry allies on team with HP ≤ unit's HP-(?<n>\d)/, "infantry allies on the map with HP ≤ unit's HP-\\k<n>"],
        [/if any foe's HP\+(?<n>[35]) ≤ unit's HP and that foe's Special is ready, (?<count>inflicts Special cooldown count\+2) on foe with the lowest HP among those foes/,
         "\\k<count> on the ready foe with the lowest HP and HP ≤ unit's HP-\\k<n>",],
        # Emblem effects
        [/Neutralizes effects that grant unit another action after combat and after unit acts and effects that are triggered at those times \(.+?\); does not apply to [^.]+/,
         "Neutralizes the effects of unit's other skills that grant unit another action after combat or after unit acts",],
        [/For each foe within (?<n>\d) spaces of unit, unit can move to the nearest spaces that are within unit's range from that foe/, "Unit can move to the nearest spaces at unit's range from a foe within \\k<n> spaces"],
        [/When unit is not equipped with a character-specific Assist skill, if a Rally or movement Assist skill is used by unit and if /,
         'If a Rally or movement Assist skill is used by unit, and if unit is not equipped with a character-specific Assist skill, and if ',],
        [/if unit's or Pair Up Cohort's Range = 2, inflicts "restricts movement to 1 space" on unit and Pair Up cohort, respectively, through their next action/,
         "if unit's Range = 2, inflicts \"restricts movement to 1 space\" on unit through its next action, and also, inflicts \"restricts movement to 1 space\" on Pair Up cohort with Range = 2 through its next action",],
        [/If foe initiates combat, triggers the following effects when determining weapon triangle:\s+(?<changes>if foe is counted as .+?) (?<note>\(if number of spaces from unit's space to foe's space ≤ 3, this effect triggers in up to 1 combat instance per turn.+?"\))\./,
         ->(m) { colors(m) },],
        [/(?<lead>If a Rally or movement Assist skill is used by unit), (?<ally>restores \d+ HP to target ally and neutralizes any ?#{KEYWORD} ?on that ally), and (?<action>grants another action to unit .+?) \("grants another action" effect and onward is (?<uses>once per turn);/mo,
         '\k<lead>, \k<ally>. \k<lead>, \k<action> (\k<uses>;',],
        # Duo effect
        [/re-enables the following weapon effects that have already been triggered:\s+effects for unit that will not trigger again for 2 turns after triggering and effects for allies that trigger for player's team only once per map/,
         "re-enables the limited effects of unit's weapon",],
        [/Grants the following effects to unit and target ally for 1 turn: from turn 1 on, (?<first>grants #{STATS}\+X) (?<x>\([^()]+\)); from turn 2 on, enables (?<two>#{KEYWORD}); from turn 3 on, grants (?<three>#{KEYWORD}); and from turn 4 on, grants (?<four>#{KEYWORD})/o,
         ->(m) { by_turn(m) },],
        # enemy skills
        [/When the holder of this seal is defeated, restores 10 HP to unit that defeats holder, (?<count>inflicts Special cooldown count\+1) on that unit after combat, and (?:an? )?(?<item>#{KEYWORD}) ?drops?/o,
         'After combat, if unit was defeated by foe, restores 10 HP to foe and \k<count> on foe. After combat, if unit was defeated by foe, drops \k<item>',],
        [/When foe with this seal is defeated, restores 10 HP to unit that defeated foe and (?<count>inflicts Special cooldown count\+1) on that unit after combat/,
         'After combat, if unit was defeated by foe, restores 10 HP to foe and \k<count> on foe',],
        [/Units on the opposing team with Range = 2 cannot move through a space adjacent to the holder of this seal\. \(Does not affect units with Pass\.\)/,
         'Foes with Range = 2 cannot move through spaces adjacent to unit (does not affect foes with Pass skills).',],
        [/Neutralizes damage outside of combat \(from skills like Poison Strike, etc\.\) except damage dealt by Specials that trigger before combat/, 'Unit takes no damage outside of combat except from area-of-effect Specials'],
        [/Against a foe equipped with this Sacred Seal, grants player's unit one of the following advantages .+?based on that unit's color:\s+(?<cases>- If .+)\z/m, ->(m) { wanderer(m) }],
        # Miracle
        [/Once per turn in player phase or enemy phase, if (?<hp>unit's HP ≥ \d+% at start of combat), and if unit triggered Miracle during combat, after the effect of Miracle, damage dealt [^()]+? reduced to 0 \((?<note>[^()]+)\), and after combat, (?<gains>.+?), and also, if unit initiates combat, (?<action>grants another action to unit)/,
         "If \\k<hp>, and if unit survived with Miracle, damage is reduced to 0 during combat (\\k<note>; #{SPENT}). " \
         "After combat, if \\k<hp>, and if unit survived with Miracle, \\k<gains> (#{SPENT}). " \
         "After combat, if \\k<hp>, and if unit survived with Miracle, and if unit initiates combat, \\k<action> (#{SPENT})",],
        # a sentence without its period
        [/\A(?<effect>Effect: ?#{KEYWORD}) (?=Accelerates|Grants HP\+)/o, '\k<effect>. '],
      ].freeze

      CONDITIONS = [
        [/\Aany foe is in cardinal directions of unit\z/, ->(_) { { 'type' => 'target_exists', 'target' => { 'who' => 'foes', 'cardinal' => true } } }],
        [/\Aunit is equipped with Miracle\z/, ->(_) { { 'type' => 'special_named', 'who' => 'unit', 'names' => ['Miracle'] } }],
        [/\Aunit survived with Miracle\z/, ->(_) { { 'type' => 'survived', 'who' => 'unit', 'special' => 'Miracle' } }],
        [/\Aunit was defeated by foe\z/, ->(_) { { 'type' => 'defeated', 'who' => 'unit' } }],
        [/\Aunit is (?<color>#{COLOR})\z/o, ->(m) { { 'type' => 'color', 'who' => 'unit', 'color' => m[:color] } }],
        [/\Afoe does not initiate combat\z/, ->(_) { { 'type' => 'initiates', 'who' => 'foe', 'negated' => true } }],
        [/\Ait is turn (?<n>\d) or earlier\z/, ->(m) { { 'type' => 'turn', 'op' => '≤', 'value' => m[:n].to_i } }],
        [/\Aunit's max HP ≥ foe's HP\+(?<n>\d)\z/,
         lambda { |m|
           { 'type' => 'count_compare', 'expr' => "unit's max HP - foe's HP", 'op' => '≥', 'value' => m[:n].to_i,
             'formula' => { 'sum' => [{ 'max_hp' => 'unit' }, { 'product' => [{ 'stat' => 'hp', 'of' => 'foe' }, -1] }] }, }
         },],
        [/\Aunit is within (?<n>\d) spaces of an ally who has HP < 100%\z/,
         ->(m) { { 'type' => 'near_ally', 'who' => 'unit', 'within' => m[:n].to_i, 'ally_hp' => { 'op' => '<', 'value' => 100 } } },],
        [/\Aunit is within (?<n>\d) spaces of (?<a>sword|magic) or (?<b>dragon|staff) ally\z/,
         ->(m) { { 'type' => 'near_ally', 'who' => 'unit', 'within' => m[:n].to_i, 'kinds' => [m[:a], m[:b]] } },],
        [/\Aunit is within (?<n>\d) spaces of an ally other than a beast or dragon ally\z/,
         ->(m) { { 'type' => 'near_ally', 'who' => 'unit', 'within' => m[:n].to_i, 'other_than' => %w[dragon beast] } },],
        [/\Aunit is within (?<n>\d) spaces of an infantry magic ally\z/,
         ->(m) { { 'type' => 'target_exists', 'target' => { 'who' => 'allies', 'within' => m[:n].to_i, 'move' => 'infantry', 'weapons' => ['magic'] } } },],
        [/\Acavalry allies within (?<n>\d) spaces use sword, lance, or axe\z/,
         ->(m) { { 'type' => 'target_exists', 'target' => { 'who' => 'allies', 'within' => m[:n].to_i, 'move' => 'cavalry', 'weapons' => %w[sword lance axe] } } },],
        [/\Aunit is within (?<n>\d) spaces of (?<count>\d) or more allies who each have total bonuses ≥ (?<total>\d+)\z/,
         lambda { |m|
           { 'type' => 'count_compare', 'expr' => "number of allies within #{m[:n]} spaces of unit with total bonuses ≥ #{m[:total]}", 'op' => '≥', 'value' => m[:count].to_i,
             'formula' => { 'count' => { 'who' => 'allies', 'within' => m[:n].to_i, 'total_bonuses' => m[:total].to_i } }, }
         },],
        [/\Aunit is not equipped with a character-specific Assist skill\z/,
         ->(_) { { 'type' => 'assist_equipped', 'who' => 'unit', 'kinds' => ['exclusive'], 'negated' => true } },],
      ].freeze

      TARGETS = [
        # a structure which has been destroyed does not count
        [/\A(?<side>your|foe's) defensive structures\z/, ->(m) { { 'who' => 'structures', 'kind' => 'defensive', 'side' => m[:side] == 'your' ? 'own' : 'foe' } }],
        [/\Aallies closest to the bottom of the map within (?<n>\d) columns centered on unit\z/, ->(m) { { 'who' => 'allies', 'columns' => m[:n].to_i, 'closest_to' => 'bottom_of_map' } }],
        [%r{\A(?:(?<adjacent>adjacent infantry) allies|allies within (?<n>\d) spaces) who use (?<weapons>[a-z/]+)\z},
         lambda { |m|
           { 'who' => 'allies', 'within' => (m[:n] || 1).to_i, 'move' => m[:adjacent] && 'infantry', 'weapons' => m[:weapons].split('/') }.compact
         },],
        [/\Aallies within (?<n>\d) spaces? other than beast or dragon allies\z/, ->(m) { { 'who' => 'allies', 'within' => m[:n].to_i, 'other_than' => %w[dragon beast] } }],
        [/\Aany foe within (?<n>\d) spaces of unit\z/, ->(m) { { 'who' => 'foes', 'within' => m[:n].to_i } }],
        [/\Aclosest foes in cardinal directions with Res ≤ unit's Res - distance × (?<n>\d)\z/,
         ->(m) { { 'who' => 'nearest_foes', 'cardinal' => true, 'filter' => { 'stat' => 'res', 'op' => '≤', 'plus' => 0, 'per_space' => -m[:n].to_i } } },],
        [/\Ainfantry allies on the map with HP ≤ unit's HP-(?<n>\d)\z/,
         ->(m) { { 'who' => 'allies', 'map' => true, 'move' => 'infantry', 'filter' => { 'stat' => 'hp', 'op' => '≤', 'plus' => -m[:n].to_i } } },],
        [/\Athe ready foe with the lowest HP and HP ≤ unit's HP-(?<n>\d)\z/,
         ->(m) { { 'who' => 'foes', 'map' => true, 'filter' => { 'stat' => 'hp', 'op' => '≤', 'plus' => -m[:n].to_i }, 'special_ready' => true, 'lowest' => ['hp'] } },],
        [/\APair Up cohort with Range = (?<range>\d)\z/, ->(m) { { 'who' => 'pair_up_cohort', 'range' => m[:range].to_i } }],
        [/\Asupport partner on the map\z/, ->(_) { { 'who' => 'support_partner' } }],
        [/\AFoes in combat with unit\z/i, ->(_) { { 'who' => 'foes', 'fighting' => 'unit' } }],
      ].freeze

      EFFECTS = [
        [/\Areduces damage dealt to unit to 0\z/i, ->(_) { { 'type' => 'invulnerable', 'who' => 'unit' } }],
        [/\Adeals a minimum of (?<n>\d) damage\z/i, ->(m) { { 'type' => 'least_damage', 'value' => m[:n].to_i } }],
        [/\Aunit takes no damage outside of combat except from area-of-effect Specials\z/i, ->(_) { { 'type' => 'no_damage_outside_combat', 'who' => 'unit' } }],
        [/\Aunit's HP can be reduced to 0 only by an attack from allied armies\z/i, ->(_) { { 'type' => 'defeated_only_by', 'by' => 'allied_armies' } }],
        [/\Aunit cannot restore its own HP\z/i, ->(_) { { 'type' => 'prevent_heal', 'who' => 'unit' } }],
        [/\Adrops (?<item>#{KEYWORD})\z/io, ->(m) { { 'type' => 'drop_item', 'item' => Vocabulary.keyword(m[:item]) } }],
        [/\Adisables unit's own skills that change attack priority\z/i, ->(_) { { 'type' => 'disable_priority_change', 'who' => 'unit' } }],
        [/\Ainflicts -(?<n>\d) on the highest stat \(Atk-(?<less>\d+)\) of foes within 3 columns centered on unit with Res ≤ unit's Res-(?<minus>\d)\z/i,
         lambda { |m|
           { 'type' => 'inflict_highest', 'value' => -m[:n].to_i, 'count' => 1, 'atk_handicap' => m[:less].to_i,
             'target' => { 'who' => 'foes', 'columns' => 3, 'filter' => { 'stat' => 'res', 'op' => '≤', 'plus' => -m[:minus].to_i } }, }
         },],
        [/\Arestores an additional (?<n>\d+) HP to target ally\z/i, ->(m) { { 'type' => 'additional_heal', 'value' => m[:n].to_i, 'target' => { 'who' => 'target_ally' } } }],
        [/\Aneutralizes the effects of unit's other skills that grant unit another action after combat or after unit acts\z/i,
         ->(_) { { 'type' => 'neutralize', 'what' => 'other_another_actions' } },],
        [/\Aunit can move to the nearest spaces at unit's range from a foe within (?<n>\d) spaces\z/i, ->(m) { { 'type' => 'warp_to_foe', 'at' => 'unit_range', 'foe_within' => m[:n].to_i } }],
        [/\Atreats (?<own>#{COLOR}) unit as (?<color>#{COLOR}) against (?<foe>#{COLOR}) foe for the weapon triangle\z/io,
         ->(m) { { 'type' => 'triangle_color', 'who' => 'unit', 'color' => m[:color], 'of' => m[:own], 'against' => m[:foe] } },],
        [/\Are-enables the limited effects of unit's weapon\z/i, ->(_) { { 'type' => 'reset_weapon_uses', 'limits' => %w[two_turns once_per_map] } }],
        [/\Afoe deals damage = (?<n>\d+)% of foe's Atk\z/i, ->(m) { { 'type' => 'damage', 'who' => 'foe', 'value' => Values.parse("#{m[:n]}% of foe's Atk") } }],
        [/\Afoe takes (?<n>\d+)% of unit's Atk less damage from unit's attacks\z/i,
         ->(m) { { 'type' => 'damage_reduction', 'who' => 'foe', 'value' => Values.parse("#{m[:n]}% of unit's Atk"), 'from' => "unit's attacks", 'strikes' => 'all' } },],
        [/\Afoe takes (?<n>\d+)% less damage from unit's area-of-effect Specials\z/i,
         ->(m) { { 'type' => 'damage_reduction', 'who' => 'foe', 'percent' => m[:n].to_i, 'from' => "unit's area-of-effect Specials", 'strikes' => 'none', 'aoe' => true } },],
      ].freeze

      module_function

      def normalize(text) = rewrite(text, WORDINGS)

      def rewrite(text, wordings)
        wordings.reduce(text) do |result, (from, to)|
          to.is_a?(Proc) ? result.gsub(from) { to.call(::Regexp.last_match) } : result.gsub(from, to)
        end
      end

      # without commas, for a target
      def slashes(weapons) = weapons.scan(/\b(?!or\b)[a-z]+/).join('/')

      # one sentence for each color, with the limit of the foes which are near
      def colors(match)
        spaces = "number of spaces from unit's space to foe's space"
        limits = { '≥ 4' => '', '≤ 3' => ' (once per turn)' }
        match[:changes].scan(/foe is counted as (\w+) and unit is (\w+), unit is counted as (\w+)/).flat_map do |foe, unit, color|
          limits.map do |only, uses|
            "If foe initiates combat, and if #{spaces} #{only}, treats #{unit} unit as #{color} against #{foe} foe for the weapon triangle during combat#{uses}."
          end
        end.join(' ')
      end

      # the bonus every time, the statuses once per turn
      def by_turn(match)
        statuses = { 2 => match[:two], 3 => match[:three], 4 => match[:four] }.map do |turn, status|
          "If it is turn #{turn} onward, grants #{status} to unit and target ally for 1 turn (once per turn)"
        end
        ["#{match[:first].sub(/\Ag/, 'G')} to unit and target ally for 1 turn #{match[:x]}", *statuses].join('. ')
      end

      # `unit` is the unit of the player, `foe` the holder of the seal
      def wanderer(match)
        cases = match[:cases].split(/(?:\A|\s+)- (?=If )/).reject(&:empty?).flat_map do |line|
          colors, rest = /\AIf (?<colors>[^:]+?), (?:grants|inflicts) [a-z ]+: (?<rest>.+)\z/m.match(line.sub(/:\s+/, ': ')).captures
          colors.scan(/#{COLOR}/o).flat_map { |color| advantages(rest).map { |effect| "If unit is #{color}, #{effect}." } }
        end
        "Foes in combat with unit gain: \"#{cases.join(' ')}\"."
      end

      ADVANTAGES = {
        /unit deals damage = (\d+% of unit's Atk)/ => 'unit deals damage = \1 during combat (excluding area-of-effect Specials)',
        /reduces damage from attacks by (\d+% of foe's Atk)/ => "reduces damage from foe's attacks by \\1 during combat (excluding area-of-effect Specials)",
        /reduces damage from foe's area-of-effect Specials by (\d+%)/ => "reduces damage from foe's area-of-effect Specials by \\1",
        /foe deals damage = (\d+% of foe's Atk)/ => 'foe deals damage = \1 during combat (excluding area-of-effect Specials)',
        /reduces damage from attacks by (\d+% of unit's Atk)/ => "foe takes \\1 less damage from unit's attacks during combat (excluding area-of-effect Specials)",
        /reduces damage from unit's area-of-effect Specials by (\d+%)/ => "foe takes \\1 less damage from unit's area-of-effect Specials",
      }.freeze

      def advantages(text)
        ADVANTAGES.filter_map { |from, to| from.match(text)&.then { |found| to.gsub('\1', found[1]) } }
      end
    end
  end
end
