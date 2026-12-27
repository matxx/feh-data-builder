# frozen_string_literal: true

module FehSkillEffects
  module Description
    # What only happens in Aether Raids: the seasons, the structures, the traps, the first turn of the defense.
    #
    # `enemy turn 1` and `enemy phase` are those of the raiders, who move first.
    module Raids
      STATS = Vocabulary::STATS
      KEYWORD = Vocabulary::KEYWORD
      SEASON = '(?:Light|Dark|Astra|Anima)'
      DEFENSE = 'if defending in Aether Raids'
      BONUSES = 'an additional (?<plus>\+\d) to each corresponding stat for unit and those allies for 1 turn'

      WORDINGS = [
        # even when the owner is defeated: any combat of its team counts
        [/#{DEFENSE}(?<season> during #{SEASON} or Chaos season)?, after combat for unit or allies on the map, (?<effect>destroys foe's .+? structure) \(triggers even if unit or ally is defeated in combat\)/io,
         "After any combat of unit's team, #{DEFENSE}\\k<season>, \\k<effect>",],
        [/While attacking in Aether Raids, if unit ends movement on a space with a Bolt Trap or a Heavy Trap(?: and that trap's level ≤ (?<level>\d))?, cancels trap's effect(?:; if unit ends movement on a space with a Hex Trap, reduces trap's trigger condition by (?<hp>\d+) HP)?(?<stacks> \(stacks with similar skills\))?/,
         ->(m) { traps(m) },],
        [/If unit is within (?<n>\d) spaces of a trap in Aether Raids, allies on the map can move to a space (?<where>within \d spaces of unit) \("trap in Aether Raids" includes any trap—triggered, disarmed, false, or otherwise\)/,
         'If unit is within \k<n> spaces of any trap, allies can move to any space \k<where>',],
        [/If (?<near>unit is within \d+ spaces of an ally, and if )?unit or (?<allies>allies within \d+ spaces of unit) have bonuses to #{STATS} after start-of-turn skills trigger, or, #{DEFENSE}, after start-of-turn skills trigger at the start of turn 1 of enemy phase, grants #{BONUSES} \((?:calculates each stat bonus independently; )?max (?<max>\d+)(?:; calculates each stat bonus independently)?\)/o,
         lambda { |m|
           near = m[:near]&.sub('and if ', '')&.sub('unit', 'if unit')
           "After start-of-turn skills trigger, also on turn 1 of enemy phase if defending in Aether Raids, #{near}grants an additional " \
             "#{m[:plus]}, up to #{m[:max]}, to each bonus on unit and #{m[:allies]}"
         },],
        [/If not defending in Aether Raids, at the start of enemy phase, if there is only one ally \(excluding unit\) with the highest (?<stat>\w+) among allies closest to foes, grants ?(?<status>#{KEYWORD}) ?to that ally/o,
         'At start of enemy phase, if not defending in Aether Raids, grants \k<status> to the one ally with the highest \k<stat> among allies closest to foes',],
        # details of a few weapons, read here because the other wordings come too late
        [/(?<=difference between stats \()maximum bonus of \+(?<max>\d+) damage; combos with skills like Phantom Spd(?=\))/, 'max \k<max>'],
        [/Restores (?<n>\d+) HP to (?<allies>allies within \d spaces of unit) after their combat/, 'For \k<allies>, restores \k<n> HP to ally after combat'],
        [/(?<miracle>unit survives with 1 HP)(?<rest>\. After combat, if unit's Special triggered, restores \d+ HP)\. \(Once per map\.\)/, '\k<miracle> (once per map)\k<rest>.'],
      ].freeze

      CONDITIONS = [
        [/\Adefending in Aether Raids during (?<season>#{SEASON}) or Chaos season\z/io,
         ->(m) { { 'type' => 'aether_raids_defense', 'seasons' => [m[:season], 'Chaos'] } },],
        [/\Anot defending in Aether Raids\z/, ->(_) { { 'type' => 'aether_raids_defense', 'negated' => true } }],
        [/\Aunit is within (?<n>\d) spaces of any trap\z/, ->(m) { { 'type' => 'near_trap', 'who' => 'unit', 'within' => m[:n].to_i } }],
      ].freeze

      TARGETS = [
        [/\Aclosest foes in cardinal directions\z/, ->(_) { { 'who' => 'nearest_foes', 'cardinal' => true } }],
      ].freeze

      EFFECTS = [
        [/\Aneutralizes Bolt and Heavy Traps(?: of level ≤ (?<level>\d))?\z/i,
         ->(m) { { 'type' => 'disarm_trap', 'traps' => %w[Bolt Heavy], 'max_level' => m[:level]&.to_i }.compact },],
        [/\Areduces the trigger condition of Hex Traps by (?<hp>\d+) HP(?<more> more)?\z/i,
         ->(m) { { 'type' => 'reduce_trap_condition', 'trap' => 'Hex', 'hp' => m[:hp].to_i, 'stacks' => m[:more] && true }.compact },],
      ].freeze

      module_function

      def normalize(text) = Remainders.rewrite(text, WORDINGS)

      def traps(match)
        attacking = 'If attacking in Aether Raids, '
        level = " of level ≤ #{match[:level]}" if match[:level]
        hex = "reduces the trigger condition of Hex Traps by #{match[:hp]} HP#{' more' if match[:stacks]}"
        ["#{attacking}neutralizes Bolt and Heavy Traps#{level}", match[:hp] && "#{attacking}#{hex}"].compact.join('. ')
      end
    end
  end
end
