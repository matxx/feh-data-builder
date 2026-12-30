# frozen_string_literal: true

module FehDataBuilder
  module Description
    # Turns of phrase of one or two skills, written like those of the others before the other grammars read them.
    module Uniques
      STATS = Vocabulary::STATS
      KEYWORD = Vocabulary::KEYWORD
      TIMING = 'At start of turn(?:, and after unit acts \(if Canto triggers, after Canto\))?'
      NEXT_ACTIONS = 'through their next actions?'
      # `if any foes have the highest Atk, Spd, Def, or Res on the enemy team, inflicts ... on those foes`
      HIGHEST_FOES = /(?<timing>#{TIMING}), if any foes have the highest (?<stats>[^.]+?) on the enemy team, inflicts (?:(?<status>#{KEYWORD} ?and ?#{KEYWORD}) ?on those foes and inflicts )?-(?<n>\d+) on (?:those foes' corresponding stat|the corresponding stat of those foes and foes within (?<splash>\d+) spaces of those foes) #{NEXT_ACTIONS}/o
      BONDED = "For support partner and for allies with the ?(?<status>#{KEYWORD}) ?effect active, (?<effect>reduces damage from foe's attacks by \\d+% during combat)".freeze
      # the limit of its uses only concerns the foes which are near
      ONCE_WHEN_NEAR = /#{BONDED} \((?<notes>[^;()]+; counts as if [^;()]+); this effect triggers only once per turn if foe initiates combat and the number of spaces from ally's space to foe's space ≤ (?<n>\d); [^()]+\)/o

      MINIMUM = "unit deals at least foe's HP - 1 damage"
      TOO_LOW = "if damage dealt prior to damage reduction calculation < foe's HP - 1, sets damage before damage reduction as foe's HP - 1"
      ONCE_PER_MAP = "effect only triggers for player's team once per map and does not stack with non-Special effects that allow unit to survive with 1 HP " \
                     "if foe's attack would reduce unit's HP to 0; when any other such effect triggers on an? (?:ally|unit) granted this effect, this effect will trigger too"
      MIRACLE = "if unit's HP > 1 and foe would reduce unit's HP to 0 during combat, unit survives with 1 HP,? and after combat, restores (?<hp>\\d+) HP to unit"
      NEAR_MIRACLE = /For unit and (?<allies>allies within \d+ spaces of unit), if unit's or ally's HP > 1 and foe would reduce HP to 0 during combat, unit or ally survives with 1 HP, and after combat, restores (?<hp>\d+) HP and grants (?<talent>#{STATS} ?【Great Talent】 ?\+\d+) to unit or ally \(for unit, the above effects will not trigger again for 2 turns after triggering; for allies, the above effects only trigger for player's team once per map; [^()]+\)/o
      # `for the closest foes in cardinal directions of unit, if unit's Res ≥ foe's Res+X (X = distance from unit to foe × 3, -5) and ...`
      FUTURE = /After foes' start-of-turn skills trigger, for the closest foes in cardinal directions of unit, if unit's Res ≥ foe's Res\+X \(X = distance from unit to foe × 3, -5\) and (?<without>#{KEYWORD}) is not active on foe,(?: (?<raid>or if it is turns 1 through 3 and unit is defending in Aether Raids during \w+ season),)? (?:that )?foe's action ends immediately,? and inflicts (?<statuses>[^.]+?) on (?:that )?foe(?=\.|\z)/o

      # `grants another action to unit after combat. (Once per turn.)`: the limit is about that sentence
      ACTION_LIMIT = /(?<=\. |\." |\A)(?<sentence>(?:[^.]|\.(?=\d))*\bgrants (?:unit )?another action\b[^.]*)\. ?\((?<note>(?:Once per turn|Activates after combat where Special is triggered\. Once per turn|(?:Effects that can trigger on turn 2(?: onward)? )?will not trigger again for 2 turns after triggering)\b[^()]*)\)\.?/i
      PER_PHASE = 'once per turn on player phase and enemy phase'
      NO_DAMAGE = "damage dealt by unit's attacks and damage from foe's attacks during that combat are reduced to 0"
      WORDINGS = [
        [ACTION_LIMIT, ->(m) { action_limit(m) }],
        [/If unit initiates combat, grants another action to unit after combat,? and (?=inflicts )/,
         'After combat, if unit initiates combat, grants another action to unit and ',],
        [/(?<=survives with 1 HP), and afterward, #{PER_PHASE}, #{NO_DAMAGE} \((?<note>[^()]+)\), and after combat, (?<effects>grants [^.]+?), and also, if unit initiated combat, (?<also>grants another action to unit)/o,
         lambda { |m|
           ". If unit's Special triggered, damage is reduced to 0 during combat (#{m[:note]}; #{PER_PHASE}). " \
             "After combat, if unit's Special triggered, #{m[:effects]} (#{PER_PHASE}). " \
             "After combat, if unit's Special triggered, and if unit initiates combat, #{m[:also]} (#{PER_PHASE})"
         },],
        [/(?<=survives with 1 HP), and #{NO_DAMAGE} \((?<note>Røkkr[^;()]+); #{PER_PHASE}; does not stack\)/o,
         " (#{PER_PHASE}; does not stack). If unit survived with this skill, damage is reduced to 0 during combat (\\k<note>)",],
        [/total value of unit's (?=Atk and Spd ?【Great Talent】)/, 'total value of '],
        # another action, limited for the whole team
        [/Once per turn for the entire map, if foe initiates combat and if (?<if>unit is defeated in combat), (?<effect>grants another action to that foe after combat) \(/,
         'If foe initiates combat, and if \k<if>, \k<effect> (once per turn for the entire map; ',],
        [/The effects of ?(?<status>#{KEYWORD}) ?inflicted on foes once per turn for the entire map can be triggered up to twice per turn for the entire map/o,
         'Foes with \k<status> can trigger it twice for the entire map',],
        # an effect with a name, and a Style which uses it
        [/Up to twice per turn, the following effect \(A\) can be triggered: (?<effect>After Canto[^.]+re-enables Canto) \(/,
         '\k<effect> (twice per turn; ',],
        # Canto
        [/(?<!【)\bCanto ?\((?<range>(?:Dist|Rem|Ally|Unit)\b[^()]*|\d)\)(?!】)/, ->(m) { canto(m[:range]) }],
        [/(?<=if target ally has already acted)(?<effect>, [^()]+ \(once per turn); this effect does not trigger if target ally has Sing or Dance(?=\))/,
         ', and if target ally does not have Sing or Dance\k<effect>',],
        [/(?<=number of Bonus effects active on unit) \(excluding stat bonuses\)(?= [≥≤])/, ', excluding stat bonuses'],
        [/On (?<when>turn \d+ onward), (?=enables )/, 'If it is \k<when>, '],
        # one more way to transform, for the units which can
        [/If unit can transform, transformation effects gain "(?<if>if [^"]+)" as a trigger condition \(in addition to existing conditions\)/,
         'At start of turn, \k<if>, unit transforms',],
        [/(?<=grants Special cooldown count-Y to unit or ally) and (?<effect>inflicts Special cooldown\+Y on foe) (?<before>before unit's or ally's first attack) during combat \((?<y>if [^;]+; otherwise, Y = \d); effects on foe's Special cooldown count trigger only if (?<if>foe's attack can trigger foe's Special);/,
         ' \k<before> during combat (\k<y>). For unit and allies within 3 rows or 3 columns centered on unit, ' \
         'if \k<if>, \k<effect> \k<before> during combat (\k<y>;',],
        [/For allies with ?【?(?<status>Fire Emblem)】? ?active, when Canto triggers, if ally is within (?<n>\d+) spaces of unit, ally can move to a space within (?<m>\d+) spaces of unit, even if that movement exceeds the Canto distance limit/,
         'Allies with 【\k<status>】 can move with Canto to a space within \k<m> spaces of unit from within \k<n> spaces',],
        # a phase is the combats which its team initiates
        [/(?<=unit has already acted at least once on the current turn, or )during enemy phase/, 'if foe initiates combat'],
        # whoever is attacked is the one protected
        [/If foe initiates combat against unit or against an ally on the map who is (?<savior>equipped with a skill that can trigger the Savior effect or has been granted the Savior effect), /,
         'For unit and allies on the map \k<savior>, if foe initiates combat, ',],
        # amounts are always rounded down
        [/(?<=【Great Talent】 among allies on the map), rounded down/, ''],
        # damage, whatever the stats
        [/For unit's first attack during combat, #{TOO_LOW}/o, "Unit#{MINIMUM.delete_prefix('unit')} with unit's first attack during combat"],
        [/for unit's first attack during combat, #{TOO_LOW}/o, "#{MINIMUM} with unit's first attack"],
        [/#{TOO_LOW}/o, MINIMUM],
        [/(?<=applied by unit's team, )damage from foe's attacks is reduced to 0(?= during combat)/, "reduces damage from foe's attacks to a maximum of 0"],
        [/At start of combat, if (?<parity>unit's and foe's HP are both odd or both even numbers), (?<effect>[^()]+) during combat \(this effect triggers if unit initiates combat or it is unit's first or second combat this turn initiated by foe where the HP conditional is met; (?<note>[^()]+)\)/,
         'If unit initiates combat, and if \k<parity>, \k<effect> during combat (\k<note>). ' \
         'If foe initiates combat, and if \k<parity>, \k<effect> during combat (\k<note>; twice per turn)',],
        [/it is unit's first combat initiated by unit against a foe that is armored or uses a sword, lance, axe, or colorless bow this turn, or it is unit's first combat initiated by such a foe this turn/,
         "it is unit's first combat this turn against an armored, sword, lance, axe, or colorless bow foe",],
        # what keeps a unit at 1 HP
        [NEAR_MIRACLE, ->(m) { near_miracle(m) }],
        [/Grants (?:(?<stats>#{STATS}\+\d+) during combat and )?"#{MIRACLE}" to (?<allies>allies within \d+ spaces of unit)/o, ->(m) { given_miracle(m) }],
        [/(?<=survives with 1 HP, and after combat, restores )(?<hp>\d+) HP and grants (?<stats>#{STATS}) ?(?<talent>【Great Talent】 ?\+\d+) to ally/o,
         '\k<hp> HP to ally and grants \k<stats> \k<talent> to ally',],
        [/this skill's effect that only triggers for player's team once per map(?= has already been triggered)/, "this skill's limited effect"],
        [/(?<=\()#{ONCE_PER_MAP}(?=\))/o, 'once per map'],
        [/If (?<near>the number of allies within \d+ spaces of unit ≥ \d+), after start-of-turn effects trigger on enemy phase or after combat initiated by foe, (?<effect>[^.()]+(?: \([^()]+\))?)/,
         'After start-of-turn effects trigger on enemy phase, if \k<near>, \k<effect>. ' \
         'After combat, if foe initiates combat, and if \k<near>, \k<effect>',],
        # the combats and the actions of the others
        [/If foe initiates combat against an ally on the map and the ally is defeated in combat, applies (?<vein>#{KEYWORD}) to unit's space and that ally's space after combat/o,
         "After ally is defeated in combat initiated by foe, applies \\k<vein> to unit's space and that ally's space",],
        [/If (?<vein>unit's space has a Divine Vein effect applied by unit's team) after combat, neutralizes that Divine Vein effect/,
         "After combat, if \\k<vein>, removes the Divine Vein of unit's space",],
        [/If unit or ally on the map initiates combat and defeats a foe with the (?<status>#{KEYWORD}) effect active during combat, (?<effect>grants [^.()]+? to unit and allies on the map) after combat/o,
         'After unit or ally defeats a foe in combat they initiate, if \k<status> is active on foe, \k<effect>',],
        [/After ally with the (?<status>#{KEYWORD}) effect active takes their action within (?<n>\d+) spaces of unit \(unless their end of action is caused by skill effects\), if unit has already acted, (?<effect>[^()]+) \(once per turn; [^()]+\)/o,
         'After ally acts, if \k<status> is active on target ally, and if unit is within \k<n> spaces of target ally, and if unit has already acted, ' \
         '\k<effect> (once per turn)',],
        [FUTURE, ->(m) { future(m) }],
        # movement
        [/For each foe on the map who has already entered combat, unit can move to the nearest spaces that are (?<n>\d) spaces away from those foes/,
         'Unit can move to the nearest spaces that are \k<n> spaces away from a foe who has entered combat',],
        [/(?<=not affected by )movement obstruction(?= effects)/, 'movement-obstruction'],
        [/If any space within (?<n>\d) spaces of unit meets any of the following conditions, unit can move to that space or any space within (?<m>\d) spaces of that space:\s+- There is an ally\.\s+- There is a Divine Vein effect applied\.\s+- It is defensive terrain\.\s+- It counts as difficult terrain, excluding impassable terrain/,
         'Unit can move to a space within \k<m> spaces of an ally, a Divine Vein effect, defensive terrain, or difficult terrain within \k<n> spaces of unit',],
        # bonuses
        [/For (?<who>unit and allies within \d+ spaces of unit), prevents the neutralization of stat bonuses and ?【Bonus】 ?effects after start-of-turn skills trigger on unit's player phase or enemy phase or when foe uses a Duo or Harmonized skill/,
         'Protects the bonuses of \k<who> from neutralization',],
        [/triggers the following effects during combat: (?<count>inflicts Special cooldown count\+\d) on foe before foe's first attack and, if foe "attacks twice," before foe's second strike also/,
         "\\k<count> on foe before foe's first attack and \\k<count> on foe before foe's second strike during combat",],
        [/Neutralizes (?<status>#{KEYWORD}) granted to unit/o, 'Unit cannot be granted \k<status>'],
        [/there is an ally on the map with (?<status>#{KEYWORD}) active and if none of the units on player team have been defeated on the current turn \(player phase and enemy phase counted separately\)/o,
         'there are 1 or more allies on the map with the \k<status> effect active, and if no unit of player team was defeated this phase',],
        [/number of allies on the map, excluding unit, with (?<status>#{KEYWORD}) active/o, 'number of allies on the map with the \k<status> effect active'],
        [HIGHEST_FOES, ->(m) { highest_foes(m) }],
        [ONCE_WHEN_NEAR, ->(m) { once_when_near(m) }],
        # a limit for the unit, another one for the allies
        [/(?<=before )their first attack(?<rest> during combat) \(Y = (?<expr>[^;()]+); max (?<own>\d+) for unit; max (?<allies>\d+) for allies\)/,
         "unit's or ally's first attack\\k<rest> (for unit, Y = \\k<expr>, max \\k<own>; for allies, Y = \\k<expr>, max \\k<allies>)",],
        [/For unit and allies on the map, deals damage = value of (?<talent>[^()]+?) \((?<a>[^()]+)\) and reduces damage from foe's attacks by value of \k<talent> \((?<b>[^()]+)\)(?=\.|\z)/,
         "For unit and allies on the map, deals damage = unit's or ally's \\k<talent> (\\k<a>) and " \
         "reduces damage from foe's attacks by unit's or ally's \\k<talent> during combat (\\k<b>)",],
        [/(?<="unit can move 1 extra space") (?<note>\(that turn only; does not stack\)) (?<to>to [^.()]+)(?= \()/, ' \k<to> \k<note>'],
        # the group is that of the ally
        [/ during ally's combat\b/, ' during combat'],
        [/if this unit's (?<stat>(?:Atk|Spd|Def|Res) [≥>] )(?:ally's )?(?=foe's)/, "if the skill owner's \\k<stat>"],
        # one threshold for each effect
        [/, and grants effects based on the total value of bonuses on the (?<n>\d+) allies with the highest bonus totals \(excluding unit\) during combat: (?<effects>If value [^.]+)/,
         ->(m) { thresholds(m) },],
        [/an additional bonus to unit's or ally's (?=#{STATS} = highest bonus on each stat between target)/o, "an additional bonus to unit or ally's "],
        [/(?<=reduces damage from foe's attacks by )(?<n>\d+)%, but if unit receives consecutive attacks, reduces damage from foe's second attack onward by (?<more>\d+)%/i,
         '\k<n>%, or \k<more>% for consecutive ones',],
        [/(?<=inflicts )"after start-of-turn skills trigger, action ends immediately" (?<note>\([^()]+\)), (?<rest>[^.]+? on foes with the highest \w+ within \d+ spaces of target foe) \(excluding target\) through their next actions/,
         '"after start-of-turn skills trigger, action ends immediately", \k<rest> through their next actions \k<note>',],
        [/If defending in Aether Raids, at the start of enemy phase, (?=grants)/, 'At start of enemy phase, if defending in Aether Raids, '],
        [/(?<= to )(?=target allies within \d+ spaces of unit (?:\([^()]*\) )?\(if support partner other than cavalry)/, 'certain '],
        [/For target, unit, and Pair Up cohorts \(if any\), grants (?<stats>#{STATS}\+\d+), (?<status>#{KEYWORD}), and ?(?<style>#{KEYWORD}) ?for 1 turn \(\k<style> ?is granted to target ally and Pair Up cohort \(if any\) only when target ally's and Pair Up cohort's Range = 1\), and also, grants (?<count>Special cooldown count-\d+)/o,
         'Grants \k<stats> and \k<status> to unit and target ally for 1 turn. Grants \k<style> to unit for 1 turn. ' \
         "If target ally's Range = 1, grants \\k<style> to target ally for 1 turn. Grants \\k<count> to unit and target ally",],
      ].freeze

      CONDITIONS = [
        [/\Aunit survived with this skill\z/, ->(_) { { 'type' => 'survived_by_skill', 'who' => 'unit' } }],
        [/\Aeffect A has remaining activations\z/, ->(_) { { 'type' => 'uses_left', 'timing' => 'after_canto', 'uses' => 2 } }],
        [/\Aunit's and foe's HP are both odd or both even numbers\z/, ->(_) { { 'type' => 'same_hp_parity' } }],
        [/\Ait is unit's first combat this turn against an armored, sword, lance, axe, or colorless bow foe\z/,
         ->(_) { { 'type' => 'first_combat_against', 'who' => 'unit', 'kinds' => ['armored', 'sword', 'lance', 'axe', 'colorless bow'] } },],
        [/\Athis skill's limited effect has already been triggered at start of combat\z/,
         ->(_) { { 'type' => 'used_on_map' } },],
        [/\Ano unit of player team was defeated this phase\z/, ->(_) { { 'type' => 'no_defeat_this_phase' } }],
        [/\A(?<status>#{KEYWORD}) ?is active on target ally\z/o,
         ->(m) { { 'type' => 'status_active', 'who' => 'target_ally', 'status' => Vocabulary.keyword(m[:status]) } },],
        [/\Aunit is within (?<n>\d+) spaces of target ally\z/, ->(m) { { 'type' => 'distance', 'op' => '≤', 'spaces' => m[:n].to_i } }],
        [/\Aunit has already acted\z/, ->(_) { { 'type' => 'acted', 'who' => 'unit' } }],
        [/\Athe total value of bonuses on the (?<n>\d+) allies with the highest bonus totals ≥ (?<value>\d+)\z/,
         lambda { |m|
           { 'type' => 'count_compare', 'op' => '≥', 'value' => m[:value].to_i,
             'formula' => { 'total' => 'bonus', 'among' => { 'who' => 'allies', 'map' => true }, 'top' => m[:n].to_i }, }
         },],
        # of a group, compared with the one who has the skill
        [/\Athe skill owner's (?<stat>Atk|Spd|Def|Res) (?<op>≥|>) (?<other>foe)'s (?<stat2>Atk|Spd|Def|Res)(?:(?<sign>[+-])(?<plus>\d+))? at start of combat\z/,
         ->(m) { Conditions.stat_compare(m.named_captures.transform_keys(&:to_sym).merge(who: 'owner')).merge('at' => 'start_of_combat') },],
      ].freeze
      EFFECTS = [
        [/\Adamage is reduced to 0\z/i, ->(_) { { 'type' => 'no_damage' } }],
        [/\Afoes with ?(?<status>#{KEYWORD}) ?can trigger it twice for the entire map\z/io,
         ->(m) { { 'type' => 'status_uses', 'status' => Vocabulary.keyword(m[:status]), 'times' => 2 } },],
        [/\Aallies with ?(?<status>#{KEYWORD}) ?can move with Canto to a space within (?<m>\d+) spaces of unit from within (?<n>\d+) spaces\z/io,
         lambda { |m|
           { 'type' => 'canto_guidance', 'within' => m[:m].to_i, 'ally_within' => m[:n].to_i, 'status' => Vocabulary.keyword(m[:status]) }
         },],
        [/\Aunit deals at least foe's HP - (?<n>\d+) damage(?<first> with unit's first attack)?\z/i,
         ->(m) { { 'type' => 'minimum_damage', 'foe_hp_minus' => m[:n].to_i, 'on' => m[:first] ? 'first' : 'all' } },],
        [/\Areduces damage from foe's attacks to a maximum of 0\z/i, ->(_) { { 'type' => 'damage_cap', 'value' => 0 } }],
        [/\Aremoves the Divine Vein of unit's space\z/i, ->(_) { { 'type' => 'remove_vein', 'of' => 'unit' } }],
        [/\Aends the action of (?<target>.+) immediately\z/i, ->(m) { { 'type' => 'end_action', 'target' => Targets.parse(m[:target]) } }],
        [/\Aunit can move to the nearest spaces that are (?<n>\d) spaces away from a foe who has entered combat\z/i,
         ->(m) { { 'type' => 'warp_to_foe', 'at' => m[:n].to_i, 'only' => 'fought' } },],
        [/\Aunit can move to a space within (?<m>\d) spaces of an ally, a Divine Vein effect, defensive terrain, or difficult terrain within (?<n>\d) spaces of unit\z/i,
         ->(m) { { 'type' => 'warp', 'within' => m[:m].to_i, 'of' => 'space', 'space_within' => m[:n].to_i, 'space_with' => %w[ally vein defensive difficult] } },],
        [/\Aallies can move to any space within (?<n>\d) spaces of unit\z/i, ->(m) { { 'type' => 'guidance', 'within' => m[:n].to_i } }],
        [/\Aprotects the bonuses of (?<target>.+) from neutralization\z/i, ->(m) { { 'type' => 'protect_bonuses', 'target' => Targets.parse(m[:target]) } }],
        [/\Aunit cannot be granted (?<status>#{KEYWORD})\z/io,
         ->(m) { { 'type' => 'immune', 'target' => { 'who' => 'unit' }, 'statuses' => [Vocabulary.keyword(m[:status])] } },],
        [/\Aany "reduces damage by X%" effect that can be triggered a limited number of times by unit's equipped Special can be triggered multiple times without limitation\z/,
         ->(_) { { 'type' => 'special_reduction_uses', 'times' => 'unlimited' } },],
        [/\Areduces damage from foe's attacks by (?<n>\d+)%, or (?<more>\d+)% for consecutive ones\z/i,
         lambda { |m|
           { 'type' => 'damage_reduction', 'percent' => m[:n].to_i, 'consecutive' => m[:more].to_i, 'from' => "foe's attacks", 'strikes' => 'all' }
         },],
      ].freeze
      TARGETS = [
        [/\Aunit and allies on the map equipped with a skill that can trigger the Savior effect or has been granted the Savior effect\z/,
         ->(_) { { 'who' => 'allies', 'include' => 'unit', 'map' => true, 'savior_skill' => true, 'savior_status' => true } },],
        [/\Aclosest foes in cardinal directions without (?<status>#{KEYWORD}) and with (?<stat>Atk|Spd|Def|Res) ≤ unit's (?:Atk|Spd|Def|Res)\+(?<plus>\d+) - distance × (?<n>\d+)\z/o,
         lambda { |m|
           { 'who' => 'nearest_foes', 'cardinal' => true, 'without' => Vocabulary.keyword(m[:status]),
             'filter' => { 'stat' => Vocabulary.stats(m[:stat]).first, 'op' => '≤', 'plus' => m[:plus].to_i, 'per_space' => -m[:n].to_i }, }
         },],
        [/\A(?<who>foes) with the highest (?<stat>Atk|Spd|Def|Res)(?: on the enemy team)?(?: and foes within (?<splash>\d+) spaces of those foes)?\z/,
         ->(m) { { 'who' => 'foes', 'highest' => Vocabulary.stats(m[:stat]), 'splash' => m[:splash]&.to_i }.compact },],
        [/\Afoes with the highest (?<stat>Atk|Spd|Def|Res) within (?<n>\d+) spaces of target(?: foe)?\z/,
         ->(m) { { 'who' => 'foes', 'highest' => Vocabulary.stats(m[:stat]), 'within' => m[:n].to_i, 'of' => 'target' } },],
        [/\Athe one ally with the highest (?<stat>Atk|Spd|Def|Res) among allies closest to foes\z/,
         ->(m) { { 'who' => 'allies', 'closest_to_foes' => true, 'highest' => Vocabulary.stats(m[:stat]), 'only_one' => true } },],
        [/\Asupport partner and allies with the ?(?<status>#{KEYWORD}) ?effect active\z/o,
         ->(m) { { 'who' => 'allies', 'map' => true, 'partner_or_status' => Vocabulary.keyword(m[:status]) } },],
      ].freeze

      module_function

      def normalize(text)
        Phrasings.rewrite(text, WORDINGS)
      end

      # `Canto (Dist.+1, Max 4)`, without the brackets of the keywords
      def canto(range)
        "【Canto (#{range.sub(/\.?(?= ?\+|[;,])/, '.').sub(/\.(?=\+)/, '. ').sub(/\A([^,;]*), M/, '\1; M')})】"
      end

      # what comes before the action in the sentence has no limit
      def action_limit(match)
        sentence = match[:sentence].sub(/\A(?<if>(?:At start of combat, )?if [^,]+), (?<rest>.+), and also, (?=(?<second>if [^,]+, )?grants (?:unit )?another action)/i) do
          found = ::Regexp.last_match
          "#{found[:if]}, #{found[:rest]}. #{found[:if]}, #{'and ' if found[:second]}"
        end
        note = match[:note].sub(/\A[A-Z]/, &:downcase).gsub(/\. Once\b/, '; once').gsub(/\. (?=[A-Z])/, '; ').delete_suffix('.')
        "#{sentence} (#{note})."
      end

      # the unit and its allies do not have the same limit
      def near_miracle(match)
        [["If unit's", 'unit', 'not again for 2 turns after triggering'],
         ["For #{match[:allies]}, if ally's", 'ally', 'once per map'],].map do |start, who, limit|
          "#{start} HP > 1 and foe would reduce #{who}'s HP to 0 during combat, #{who} survives with 1 HP, and after combat, " \
            "restores #{match[:hp]} HP to #{who} and grants #{match[:talent]} to #{who} (#{limit})"
        end.join('. ')
      end

      def given_miracle(match)
        stats = "Grants #{match[:stats]} to #{match[:allies]} during combat. " if match[:stats]
        "#{stats}For #{match[:allies]}, if ally's HP > 1 and foe would reduce ally's HP to 0 during combat, ally survives with 1 HP, " \
          "and after combat, restores #{match[:hp]} HP to ally"
      end

      def future(match)
        foes = "closest foes in cardinal directions without #{match[:without]} and with Res ≤ unit's Res+5 - distance × 3"
        "After start-of-turn effects trigger on enemy phase, ends the action of #{foes} immediately and " \
          "inflicts #{match[:statuses]} on #{foes} through their next actions#{raid_future(match)}"
      end

      # `or if it is turns 1 through 3 and unit is defending in Aether Raids during Anima season`: whatever their Res
      def raid_future(match)
        raid = /turns 1 through (?<n>\d) and unit is (?<defense>defending in Aether Raids during \w+ season)/.match(match[:raid].to_s)
        return unless raid

        foes = 'closest foes in cardinal directions'
        ". After start-of-turn effects trigger on enemy phase, if it is turn #{raid[:n]} or earlier, and if #{raid[:defense]}, " \
          "ends the action of #{foes} immediately and inflicts #{match[:statuses]} on #{foes} through their next actions"
      end

      # one sentence for each stat
      def highest_foes(match)
        match[:stats].scan(/Atk|Spd|Def|Res/).flat_map do |stat|
          foes = "foes with the highest #{stat}"
          around = match[:splash] ? "#{foes} and foes within #{match[:splash]} spaces of those foes" : foes
          ["#{match[:timing]}, inflicts #{stat}-#{match[:n]} on #{around} through their next actions",
           match[:status] && "#{match[:timing]}, inflicts #{match[:status]} on #{foes} through their next actions",].compact
        end.join('. ')
      end

      # `If value ≥ 20, <effect>; if value ≥ 40, <effect>; and if value ≥ 60, <effect>, and also, <effect>`
      def thresholds(match)
        total = "the total value of bonuses on the #{match[:n]} allies with the highest bonus totals ≥ "
        parts = match[:effects].split(/; (?:and )?(?=if value)/).flat_map do |part|
          value = part[/\A[Ii]f value ≥ (\d+), /, 1]
          part.sub(/\A[Ii]f value ≥ \d+, /, '').split(', and also, ').map do |effect|
            condition = effect.start_with?('if ') ? "and #{effect}" : effect
            "During combat, if #{total}#{value}, #{condition}"
          end
        end
        " during combat. #{parts.join('. ')}"
      end

      def once_when_near(match)
        group = "For support partner and allies with the #{match[:status]} effect active"
        spaces = "the number of spaces from unit's space to foe's space"
        "#{group}, if ally initiates combat or #{spaces} ≥ #{match[:n].to_i + 1}, #{match[:effect]} (#{match[:notes]}). " \
          "#{group}, if foe initiates combat and #{spaces} ≤ #{match[:n]}, #{match[:effect]} (#{match[:notes]}; once per turn)"
      end
    end
  end
end
