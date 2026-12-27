# frozen_string_literal: true

module FehSkillEffects
  module Description
    # The wordings of book 3, written like those of the later books. They are read first.
    module Equivalents
      STATS = Vocabulary::STATS
      ALL_STATS = 'Atk/Spd/Def/Res'
      FOUR = %w[Atk Spd Def Res].freeze
      SIDES = %w[unit foe].freeze
      RANGED = 'bow, dagger, magic, or staff'
      NOT_BEASTS = 'allies other than beast or dragon allies'

      # --- moments and conditions
      CONDITIONS = [
        [/the number of (?<a>foes|allies) within (?<n>\d) spaces \(excluding (?:target|unit)\) (?<op>[≥>]) the number of (?<b>foes|allies) within \k<n> spaces \(excluding (?:target|unit)\)/,
         ->(m) { "#{nearby(m[:a], m[:n])} #{m[:op]} #{nearby(m[:b], m[:n])}" },],
        [/(?<=, )if unit is not adjacent to any ally, or if (?=foe's HP ≥ \d+% at start of combat, grants)/, 'or if unit is not adjacent to any ally, or if '],
        [/If an? #{RANGED} foe initiates combat and (?<near>unit is within \d spaces of an ally), (?<effects>unit can counterattack regardless of foe's range and foe cannot make a follow-up attack), but after combat, if unit attacked, (?<hurt>deals \d+ damage to nearest ally)/o,
         "If foe initiates combat, and if foe uses #{RANGED}, and if \\k<near>, \\k<effects>. " \
         "After combat, if foe initiates combat, and if foe uses #{RANGED}, and if \\k<near>, and if unit attacked, \\k<hurt>",],
        [/if both unit's and foe's HP = 100% or if both unit's and foe's HP < 100%, /, 'if unit and foe are both at full HP or both damaged, '],
        [/both unit's and foe's HP = 100%/, "both unit's and foe's HP ≥ 100%"],
        [%r{(?<=if unit's Atk > foe's Atk) and/or 1 extra space of movement granted by another skill is active on unit}i, ' or 【Mobility increased】 is active on unit'],
        [/if a negative status effect is active on unit, /, 'if 【Penalty】 is active on unit, '],
        [%r{a penalty inflicted by a skill like Panic or Threaten and/or a negative status effect \(preventing counterattacks or restricting movement\) is active on foe}, '【Penalty】 is active on foe'],
        [/(?<=if unit's Spd > foe's Spd )at start of combat or during combat/i, 'at start of combat or later'],
        [/When under player's control, unit gains: "If unit initiates combat, (?<effects>[^."]+)\."/, 'If unit is controlled by the player, and if unit initiates combat, \k<effects>.'],
        [/if unit is adjacent to only dragon allies or if unit is not adjacent to any ally, (?<stats>grants #{STATS}\+\d+) to unit and (?<move>unit can move 1 extra space)\. \(That turn only\. Does not stack\.\)/o,
         'if unit is not adjacent to an ally other than dragon allies, \k<stats> and "\k<move>" to unit for 1 turn. (That turn only. Does not stack.)',],
      ].freeze

      # --- the units concerned
      GROUPS = [
        [/(?<=At start of turn, )if foe's HP ≤ unit's HP-(?<n>\d) and foe is in cardinal directions, inflicts ?(?<status>【[^】]+】) ?on foe\./,
         "inflicts \\k<status> on foes in cardinal directions with HP ≤ unit's HP-\\k<n> through their next actions.",],
        [/\(Excludes unit\.\) At start of any ally's combat, if (?<hp>ally's HP ≥ \d+%), (?<grants>grants #{STATS}\+\d+ to ally during combat)\./o,
         'For allies on the map, if \k<hp> at start of combat, \k<grants>.',],
        [/If a foe initiates combat against an ally within (?<n>\d) spaces of unit, (?<grants>grants #{STATS}\+\d+) to that ally during combat/o,
         'For allies within \k<n> spaces of unit, if foe initiates combat, \k<grants> to ally during combat',],
        [/At start of ally's combat, if unit is within (?<n>\d) spaces of any allies with (?<filter>\w+ > unit's \w+), (?<grants>grants #{STATS}\+\d+) to those allies during combat/o,
         'For allies within \k<n> spaces of unit with \k<filter>, \k<grants> to ally during combat',],
        [/At start of unit's combat, (?=if unit is not within)/, 'At start of combat, '],
        [/Grants allies within (?<n>\d) spaces bonus to (?<stats>#{STATS}) during combat = current bonus on each of unit's stats/o,
         "For allies within \\k<n> spaces of unit, grants bonus to ally's \\k<stats> during combat = current bonus on each stat of the skill owner",],
        [/At start of turn, if any foes have the highest Atk, Spd, Def, or Res on the enemy team, inflicts ?(?<status>【[^】]+】) ?on those foes\./,
         ->(m) { FOUR.map { |stat| "At start of turn, inflicts #{m[:status]} on foes with the highest #{stat} through their next actions." }.join(' ') },],
      ].freeze

      # --- the effects
      EFFECTS = [
        [/(?<deals>Deals damage = \d+% of unit's Atk), but after combat, if unit attacked, (?=deals \d+ damage to unit)/, '\k<deals>. After combat, if unit attacked, '],
        [/(?<=unit makes a guaranteed follow-up attack and foe cannot)(?=\.)/, ' make a follow-up attack'],
        [/of the difference between stats/, 'of difference between stats'],
        [/(?<boosts>boosts unit's #{STATS} by number of allies within \d spaces × \d)\. \(Maximum bonus of \+(?<max>\d) to each stat\.\)/o, '\k<boosts> (max \k<max>).'],
        [/Grants #{ALL_STATS}\+X\. (?=\(Calculates X based on number of allies within \d spaces of unit)/o, "Grants #{ALL_STATS}+X during combat. "],
        [/(?<=through their next actions), and if bonus was granted to unit, (?=deals \d+ damage to unit)/, ". After combat, if unit's HP ≥ 50% at start of combat, and if unit attacked, "],
        [/reduces foe's (?<stats>#{STATS}) by (?<n>\d+% of difference between stats) during combat\. \((?<when>Calculates reduction before combat)\. Maximum penalty of -(?<max>\d)\.\)/o,
         "inflicts penalty on foe's \\k<stats> during combat = \\k<n> (max \\k<max>). (\\k<when>.)",],
        [/if no effect neutralizes penalties to foe's #{ALL_STATS}, inflicts penalty on each of those stats during combat = (?<n>\d) - current penalty on each of those stats \(min: 0; calculates each stat penalty independently\)\./o,
         ->(m) { by_stat(m[:n]) },],
        [/neutralizes unit's penalties and foe's bonuses (?<note>\([^)]*\)), and (?=disables)/, "neutralizes unit's penalties, neutralizes foe's bonuses \\k<note>, and "],
        [/(?<=grants bonus to )(?<stats>#{STATS}) during combat = (?<penalty>current penalty on each of )target's stats/io, "unit's \\k<stats> during combat = \\k<penalty>foe's stats"],
        [/number of dragon allies and allies that have "effective against dragons" within (?<n>\d) spaces ?× ?(?<times>\d)\. Maximum bonus of \+(?<max>\d) to each stat\.\)/,
         'number of allies who are dragons or effective against dragons within \k<n> spaces × \k<times>; max \k<max>.)',],
        [/At start of combat, if unit's #{ALL_STATS} < that of an ally within (?<n>\d) spaces, grants \+(?<plus>\d) to unit's corresponding stat during combat\./o,
         ->(m) { FOUR.map { |stat| "At start of combat, if unit is within #{m[:n]} spaces of any allies with #{stat} > unit's #{stat}, grants #{stat}+#{m[:plus]} to unit during combat." }.join(' ') },],
        [/highest bonus on #{NOT_BEASTS} within (?<n>\d) spaces/o, "highest bonus on each stat among #{NOT_BEASTS} within \\k<n> spaces of unit"],
        [/total value of bonuses on the (?<top>\d) #{NOT_BEASTS} with the highest bonus totals within (?<n>\d) spaces; max\. (?<max>\d+)/o,
         "sum of the \\k<top> highest total bonuses among #{NOT_BEASTS} within \\k<n> spaces of unit; max \\k<max>",],
        [/(?<=if unit attacked, )resets Special cooldown of (?<who>target and foes within \d spaces of target), and inflicts/, 'resets Special cooldown of \k<who> and inflicts'],
        [%r{(?<if>If unit is within \d spaces of an ally), (?<grants>grants #{STATS}\+\d+) and (?<blocks>neutralizes effects that guarantee foe's follow-up attacks) during combat, but after combat, if unit attacked, inflicts Atk/Spd/Def/ ?Res(?<n>-\d+) on nearest ally through its next action}o,
         "\\k<if>, \\k<grants> to unit and \\k<blocks> during combat. After combat, \\k<if>, and if unit attacked, inflicts #{ALL_STATS}\\k<n> on nearest ally through its next action",],
        [/(?<=After combat, )If (?=unit is within)/, 'if '],
        [/(?<first>At the start of turn 1, deals \d+ damage to all foes), and if defending in Aether Raids/, '\k<first>. At start of turn, if it is turn 1, and if defending in Aether Raids'],
      ].freeze

      EFFECT_GRAMMAR = [
        [/\Aresets Special cooldown of (?<who>.+)\z/i, ->(m) { { 'type' => 'reset_cooldown', 'target' => Targets.parse(m[:who]) } }],
        [/\A(?<color>red|blue|green|colorless) tomes are effective against unit\z/i,
         ->(m) { { 'type' => 'weakness', 'who' => 'unit', 'weapons' => ["#{m[:color].downcase} tome"] } },],
        [/\Adestroys nearest offensive structure\z/i, ->(_) { { 'type' => 'destroy_structure', 'structure' => 'nearest offensive' } }],
        [/\Adestroys offensive structure within same column as unit\z/i, ->(_) { { 'type' => 'destroy_structure', 'structure' => 'offensive in same column' } }],
      ].freeze

      CONDITION_GRAMMAR = [
        [/\A(?<a>number of (?:foes|allies) within \d spaces of unit(?: other than target)?) (?<op>[≥>]) (?<b>number of (?:foes|allies) within \d spaces of unit(?: other than target)?)\z/,
         ->(m) { compare_counts(m) },],
        [/\Aunit is (?<not>not )?within (?<n>\d) spaces of any allies with (?<stat>Atk|Spd|Def|Res) > unit's \k<stat>\z/, ->(m) { better_ally(m) }],
        [/\Aunit and foe are both at full HP or both damaged\z/,
         lambda { |_|
           pairs = [['=', 100], ['<', 100]].map do |op, value|
             { 'all' => SIDES.map { |who| { 'type' => 'hp_percent', 'who' => who, 'op' => op, 'value' => value } } }
           end
           { 'any' => pairs }
         },],
        [/\Aunit's Spd > foe's Spd at start of combat or later\z/,
         lambda { |_|
           faster = Conditions.parse("unit's Spd > foe's Spd")
           { 'any' => [faster.merge('at' => 'start_of_combat'), faster.merge('at' => 'after_stat_changes')] }
         },],
        [/\Ait is turn (?<n>\d)\z/, ->(m) { { 'type' => 'turn', 'op' => '=', 'value' => m[:n].to_i } }],
        [/\Aunit is controlled by the player\z/, ->(_) { { 'type' => 'player_controlled', 'who' => 'unit' } }],
        [/\Aunit is not adjacent to an ally other than dragon allies\z/,
         ->(_) { { 'type' => 'adjacent_allies', 'op' => '≤', 'value' => 0, 'other_than' => ['dragon'] } },],
        [/\Adefending in Aether Raids during (?<season>Light|Dark|Astra|Anima) season\z/i, ->(m) { { 'type' => 'aether_raids_defense', 'season' => m[:season].capitalize } }],
      ].freeze

      TARGET_GRAMMAR = [
        [/\Afoes within (?<n>\d) spaces of unit other than target\z/, ->(m) { { 'who' => 'foes', 'within' => m[:n].to_i, 'without_target' => true } }],
        [/\Aunit and (?<allies>(?:sword|lance|axe|bow|dagger|magic|staff|dragon|beast)[a-z, ]* allies within \d spaces)\z/,
         ->(m) { Targets.parse(m[:allies]).merge('include' => 'unit') },],
        [/\Aunit and allies with HP < unit's HP\z/,
         ->(_) { { 'who' => 'allies', 'include' => 'unit', 'map' => true, 'filter' => { 'stat' => 'hp', 'op' => '<' } } },],
        [/\Afoes in cardinal directions with HP ≤ unit's HP-(?<n>\d)\z/,
         ->(m) { { 'who' => 'foes', 'cardinal' => true, 'filter' => { 'stat' => 'hp', 'op' => '≤', 'plus' => -m[:n].to_i } } },],
        [/\A#{NOT_BEASTS} within (?<n>\d) spaces of unit\z/o, ->(m) { { 'who' => 'allies', 'within' => m[:n].to_i, 'other_than' => %w[dragon beast] } }],
        [/\Aallies who are dragons or effective against dragons within (?<n>\d) spaces\z/,
         ->(m) { { 'who' => 'allies', 'within' => m[:n].to_i, 'weapons' => ['dragon'], 'or_effective' => 'dragon' } },],
      ].freeze

      TERMS = [
        [/\Acurrent bonus on each stat of the skill owner\z/, ->(_) { { 'each' => 'bonus', 'of' => 'owner' } }],
        [/\Ahighest bonus on each stat among (?<area>#{NOT_BEASTS} within \d spaces of unit)\z/o, ->(m) { Formula.among({ 'each' => 'bonus' }, m[:area]) }],
        [/\Asum of the (?<top>\d) highest total bonuses among (?<area>#{NOT_BEASTS} within \d spaces of unit)\z/o,
         ->(m) { Formula.among({ 'total' => 'bonus', 'top' => m[:top].to_i }, m[:area]) },],
      ].freeze

      TABLES = [CONDITIONS, GROUPS, EFFECTS].freeze

      module_function

      def normalize(text)
        TABLES.reduce(text) { |result, table| Phrasings.rewrite(result, table) }
      end

      # The unit in combat with unit is not counted.
      def nearby(who, spaces) = "number of #{who} within #{spaces} spaces of unit#{' other than target' if who == 'foes'}"

      def by_stat(value)
        FOUR.map do |stat|
          "if no effect neutralizes penalties to foe's #{stat}, inflicts penalty on foe's #{stat} = #{value} - current penalty on foe's #{stat} (min 0) during combat"
        end.join(', and also, ').concat('.')
      end

      def compare_counts(match)
        first, second = [match[:a], match[:b]].map { |expr| { 'count' => Targets.parse(expr.delete_prefix('number of ')) } }
        { 'type' => 'count_compare', 'expr' => "#{match[:a]} - #{match[:b]}", 'op' => match[:op], 'value' => 0,
          'formula' => { 'sum' => [first, { 'product' => [second, -1] }] }, }
      end

      def better_ally(match)
        filter = { 'stat' => match[:stat].downcase, 'op' => '>' }
        { 'type' => 'count_compare', 'expr' => "number of allies within #{match[:n]} spaces with #{match[:stat]} > unit's #{match[:stat]}",
          'op' => match[:not] ? '=' : '≥', 'value' => match[:not] ? 0 : 1,
          'formula' => { 'count' => { 'who' => 'allies', 'within' => match[:n].to_i, 'filter' => filter } }, }
      end
    end
  end
end
