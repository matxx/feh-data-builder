# frozen_string_literal: true

module FehSkillEffects
  module Description
    # Cadenza (attacking again after combat), and what depends on it or on the foes an area-of-effect Special hit.
    #
    # `enables 【Cadenza】 against any foe within X spaces of unit after combat (excluding after 【Cadenza】; X = unit's
    # attack range +1; once per turn)`
    # => `{ 'type' => 'cadenza', 'area' => { 'of' => 'unit', 'range_plus' => 1 }, 'per_turn' => 1 }`
    #
    # - `repeats`: again after a Cadenza against a foe of the same area;
    # - `shared`: the uses are counted for the whole team;
    # - `only`: `fought`, the foes which entered combat on the map or were hit by an area-of-effect Special this turn.
    module Cadenza
      FOUGHT_MAP = 'has entered combat aside from this combat on (?:the current|this) map'
      HIT = 'hit by an area-of-effect Special on the current turn'
      WORDINGS = [
        [/After combat initiated by unit and after subsequent ?【Cadenza】 ?combat, enables ?【Cadenza】/,
         'If unit initiates combat, after combat, enables repeated 【Cadenza】',],
        [/After combat and after subsequent ?【Cadenza】 ?combat, if unit's Special triggered before initial combat, enables ?【Cadenza】/,
         "If unit initiates combat and unit's Special triggered, after combat, enables repeated 【Cadenza】",],
        # the unit or ally who attacks is the one who can attack again
        [/If unit or ally on the map initiates combat and the Feud effect triggers on foe during that combat, enables/,
         'For unit and allies on the map, if unit or ally initiates combat and the Feud effect triggers on foe, enables',],
        [/(?<=Cadenza】against any foe within Z spaces of unit) or ally(?= after combat)/, ''],
        # several effects after combat, and the Cadenza of the same sentence
        [/,? triggers the following effects after combat \(excluding after ?【Cadenza】\); (?<penalty>inflicts\b[^:]+): applies (?<vein>Divine Vein \(\w+\)) (?<area>[^;]+); (?<cadenza>enables ?【Cadenza】 ?against [^.(]+?)(?= \(once per turn\))/,
         ' and if unit has not triggered Cadenza, \k<penalty> after combat and applies 【\k<vein>】 \k<area> after combat. ' \
         'If unit initiates combat, \k<cadenza> after combat',],
        # `if A, B, or C, unit's first follow-up ...`
        [/If unit's (?:area-of-effect )?Special triggered before this combat, unit's Special was ready at start of combat, or unit has/,
         "If unit's Special triggered before this combat or is ready at start of combat, or if unit has",],
        [/After combat initiated by unit, (?=restores )/, 'If unit initiates combat, after combat, '],
        [/(?<=deals )an additional (?=\+\d+ damage)/, ''],
        [/(?<=unit's first follow-up )(?=deals )/, 'attack '],
      ].freeze
      CONDITIONS = [
        [/\Aunit (?<no>has not )?(?:has )?trigger(?:s|ed) ?(?:Cadenza|【Cadenza】)\z/,
         ->(m) { { 'type' => 'cadenza', 'who' => 'unit', 'negated' => m[:no] && true }.compact },],
        [/\Aunit initiates combat and foe #{FOUGHT_MAP} or has been #{HIT}\z/o,
         ->(_) { { 'all' => [{ 'type' => 'initiates', 'who' => 'unit' }, { 'any' => [entered, hit] }] } },],
        [/\Aunit initiated combat\z/, ->(_) { { 'type' => 'initiates', 'who' => 'unit' } }],
        [/\Aunit's Special triggered before this combat or is ready at start of combat\z/,
         ->(_) { { 'type' => 'special_before_combat', 'who' => 'unit' } },],
        [/\Afoe #{FOUGHT_MAP}\z/o, ->(_) { entered }],
        [/\Aunit deals damage to (?<n>\d+) or more foes at the same time using a Special\z/,
         ->(m) { { 'type' => 'special_hits', 'who' => 'unit', 'op' => '≥', 'value' => m[:n].to_i } },],
        [/\Athe Feud effect triggers on foe\z/, ->(_) { { 'type' => 'feud_triggers', 'who' => 'foe' } }],
      ].freeze
      NUMBERS = { 'two' => 2, 'three' => 3 }.freeze
      N = '(?<n>\d+|[XYZ]|two|three)'
      AREAS = [
        [/\Awithin (?<n>\d+) rows and \k<n> columns centered on target\z/, ->(m) { { 'of' => 'target', 'square' => m[:n].to_i } }],
        [/\Awithin (?:a distance of #{N}|#{N} spaces of unit)\z/o, ->(m) { { 'of' => 'unit', 'within' => number(m[:n]) } }],
        [/\Aon target's space and any foe within (?<n>\d+) spaces in cardinal directions of that target's space\z/,
         ->(m) { { 'of' => 'target', 'within' => m[:n].to_i, 'cardinal' => true } },],
        [/\Awithin a distance equal to the range of unit's area-of-effect Special\z/, ->(_) { { 'of' => 'target', 'special' => true } }],
      ].freeze
      EFFECT = /\Aenables (?<repeated>repeated )? ?【Cadenza】 ?against (?:any foe|foes) (?<area>.+?)(?<fought> who have entered combat on the current map or have been #{HIT})?\z/
      FIRST_FOLLOW_UP = /\Aunit's first follow-up attack deals (?:damage = (?<n>\d+)% of (?<who>unit|foe)'s (?<stat>Atk|Spd|Def|Res)|\+(?<x>\d+|[XYZ]) damage)\z/i
      EFFECTS = [
        [EFFECT, ->(m) { effect(m) }],
        [FIRST_FOLLOW_UP, ->(m) { { 'type' => 'damage', 'value' => first_follow_up(m), 'on' => 'first_follow_up' } }],
      ].freeze
      TARGETS = [
        [/\Afoes within (?<n>\d+) rows and \k<n> columns centered on target\z/,
         ->(m) { { 'who' => 'foes', 'square' => m[:n].to_i, 'of' => 'target', 'include' => 'target' } },],
      ].freeze
      # the attack range of who attacks again
      RANGE = /\b(?<name>[XYZ]) = (?:(?:unit's|ally's) (?:attack )?range|attack range of unit or ally who triggers Cadenza) \+(?<plus>\d+)/
      TEAM = /for (?:the )?(?:whole team|entire map)/
      TWICE = /\bup to twice per turn\b/

      module_function

      def normalize(text)
        text = WORDINGS.reduce(text) { |result, (from, to)| result.gsub(from, to) }
        text.gsub(/(?<!【)\bCadenza】/, '【Cadenza】')
      end

      def entered
        { 'type' => 'entered_combat_on_map', 'who' => 'foe' }
      end

      def hit
        { 'type' => 'hit_by_area_special', 'who' => 'foe' }
      end

      def first_follow_up(match)
        return Vocabulary.amount(match[:x]) if match[:x]

        Values.stat_share(match[:n].to_i, match[:who], Vocabulary.stats(match[:stat]).first)
      end

      def number(text)
        NUMBERS[text] || Vocabulary.amount(text)
      end

      def effect(match)
        area = AREAS.filter_map { |pattern, builder| pattern.match(match[:area])&.then { |found| builder.call(found) } }.first
        return unless area

        { 'type' => 'cadenza', 'area' => area, 'repeats' => match[:repeated] && true, 'only' => match[:fought] && 'fought' }.compact
      end

      # The notes of the sentence tell the range and the uses: they go into the effect.
      def call(parsed)
        NoteData.each_node(parsed) do |node|
          next unless node.is_a?(Hash) && node['effects'].is_a?(Array)

          effect = [node, *node['also']].flat_map { |clause| clause['effects'] }.find { |one| one['type'] == 'cadenza' }
          complete(node, effect) if effect && !effect['per_turn']
        end
        parsed
      end

      def complete(node, effect)
        text = Array(node['notes']).map { |note| note['text'] }.join('; ')
        extend_range(effect['area'], RANGE.match(text))
        return if effect['area']['within'].is_a?(String)

        effect.merge!(limits(text))
        %w[notes variables uses uses_per].each { |key| node.delete(key) }
      end

      def limits(text)
        { 'per_turn' => text.match?(TWICE) ? 2 : 1, 'shared' => text.match?(TEAM) || nil }.compact
      end

      def extend_range(area, range)
        return unless range && area['within'] == range[:name]

        area.delete('within')
        area['range_plus'] = range[:plus].to_i
      end
    end
  end
end
