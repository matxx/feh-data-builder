# frozen_string_literal: true

module FehDataBuilder
  module Description
    # Read the data that the parenthesized notes hold, and set it on the node that owns them:
    # - `variables`: the definitions of `X`, `Y`, `Z`:
    #   `{ 'X' => { 'cases' => [{ 'for' => <target>, 'value' => <value> }, ...], 'max' => 14 } }`;
    #   a case has `if` (a condition), `for` (a target) or nothing (`otherwise`, or the only case);
    # - `uses` and `uses_per`: `once per combat` => 1, 'combat'; `twice per turn` => 2, 'turn';
    #   `once per turn for the entire map` => 1, 'map_turn'; `... on player phase and enemy phase` => 1, 'phase';
    #   both => 1, 'map_phase'.
    # - `except`: a condition which stops the node (`excluding when unit's Savior effect triggers`).
    # - `only_if`: one more condition (`triggers only when unit's Range = 1`).
    # - `as_special`: the damage reductions of the node count as those of a Special.
    # The notes stay as they are, for display.
    module NoteData
      VARIABLE = /\A(?:(?<case>.+?),? )?(?<name>[ABXYZ]) ?= (?<expr>.+)\z/
      # `max 14; if <condition>, value is treated as 14`, `Y = ...; max 3; if <condition>, Y is treated as 3`
      TREATED_AS = /\A(?<case>if .+), (?:then the )?(?:value|[XYZ]) is treated as (?<n>\d+)\z/
      USES = /\b(?<count>once|twice) per (?<per>turn for the entire map|turn for player's whole team|turn on player phase and enemy phase(?: for the entire map)?|combat|turn|map)\b/i
      # a longer one is for the whole team, or once in each phase of the turn
      PERIODS = {
        'combat' => 'combat', 'turn' => 'turn', 'map' => 'map',
        'turn for the entire map' => 'map_turn', "turn for player's whole team" => 'map_turn',
        'turn on player phase and enemy phase' => 'phase',
        'turn on player phase and enemy phase for the entire map' => 'map_phase',
      }.freeze
      # the turn when it triggers, and the next two
      NOT_AGAIN = /\bnot (?:trigger )?again for 2 turns after triggering\b/
      FIRST_COMBAT = /\bonly applies to first combat per turn when Style is used by unit\b/
      AS_SPECIAL = /\bcounts as if damage reduction is from a Special\b/
      # `Y = ...; if <condition>, max 60%; otherwise, max 40%`
      CASE_LIMIT = /\A(?:(?<case>if .+)|otherwise), (?<limit>max \d+%?)\z/
      TURN_CASES = {
        /\Aon (?<turns>turns \d+ through \d+)\z/ => ->(m) { Conditions.parse(m[:turns]) },
        /\Aon turn (?<n>\d+)\z/ => ->(m) { { 'type' => 'turn', 'op' => '=', 'value' => m[:n].to_i } },
        /\Aon (?<parity>odd|even)-numbered turns\z/ => ->(m) { { 'type' => "#{m[:parity]}_turn" } },
      }.freeze

      module_function

      # Three passes: every note is read before the variables are hoisted, then lent.
      def call(parsed)
        [
          ->(node) { read(node) if node.is_a?(Hash) && node['notes'].is_a?(Array) },
          ->(node) { hoist(node) if node.is_a?(Hash) && node.key?('effects') },
          ->(node) { lend_to_previous(node) if node.is_a?(Array) },
        ].each { |pass| each_node(parsed, &pass) }
        lend_to_all(parsed['body'])
        parsed['body'].each { |paragraph| lend_to_next(paragraph) }
        GreatTalent.call(parsed)
        FirstAttack.call(parsed)
        Partners.call(parsed)
        parsed
      end

      # A variable defined in the note of one effect is used by the other effects of the sentence
      # (`unit deals +X damage (X = 20% of unit's Spd), reduces damage from foe's first attack by X`).
      def hoist(clause)
        found = {}
        each_node(clause) { |node| found.merge!(node['variables']) if node.is_a?(Hash) && node['variables'] }
        clause['variables'] = found.merge(clause['variables'] || {}) if found.any?
      end

      # a paragraph which only defines a variable, at the end: for every sentence before it
      def lend_to_all(paragraphs)
        paragraphs.each_with_index do |paragraph, index|
          next unless paragraph.size == 1 && paragraph.first['variables'] && !paragraph.first.key?('effects')

          paragraphs.first(index).flatten.grep(Hash).each do |sentence|
            next unless sentence['effects']

            sentence['variables'] = paragraph.first['variables'].merge(sentence['variables'] || {})
          end
        end
      end

      # `... (X = <definition>). If foe's attack triggers foe's Special, reduces damage by X × 3`; the definition can
      # also come with the last sentence which uses it
      def lend_to_next(sentences)
        sentences.grep(Hash).each_cons(2) do |previous, sentence|
          previous['variables'] = sentence['variables'] if sentence['variables'] && undefined_variable?(previous)
          next unless previous['variables'] && sentence['effects']

          sentence['variables'] = previous['variables'].merge(sentence['variables'] || {})
        end
      end

      def undefined_variable?(sentence)
        !sentence['variables'] && sentence['effects'].to_s.match?(/"[XYZ]"/)
      end

      # `Grants Atk+X to unit. (X = ...)`: a sentence made of a note is about the one before it
      def lend_to_previous(sentences)
        sentences.each_cons(2) do |previous, sentence|
          next unless previous.is_a?(Hash) && sentence.is_a?(Hash) && !sentence.key?('effects')

          lend(previous, sentence)
        end
      end

      def lend(previous, sentence)
        previous.merge!(sentence.slice('except', 'variables')) do |key, own, lent|
          key == 'variables' ? { **lent, **own } : own
        end
        clause = previous['also']&.last || previous
        lend_uses(clause, sentence)
        not_lent(sentence, previous, clause)
      end

      # the sentence before already has another limit or definition: the note is not read, see `Reminders`
      def not_lent(sentence, previous, clause)
        sentence.delete('except') if sentence['except'] != previous['except']
        sentence['variables']&.select! { |name, definition| previous['variables'][name] == definition }
        return if !clause['uses'] || clause.slice('uses', 'uses_per') == sentence.slice('uses', 'uses_per')

        %w[uses uses_per].each { |key| sentence.delete(key) }
      end

      # `Additional action granted once per turn only` is not about the other effects
      def lend_uses(clause, sentence)
        return unless clause['effects']
        return if Array(sentence['notes']).none? { |note| note['text']&.match?(/(?:\A|; |\. )(?:once|twice) per /i) }

        clause.merge!(sentence.slice('uses', 'uses_per')) { |_, own, _| own }
      end

      def read(node)
        texts = node['notes'].filter_map { |note| note.is_a?(String) ? note : note['text'] }
        NoteLimits.call(node, texts)
        Veins.exclude(node, texts)
        Savior.except(node, texts)
        Engage.only(node, texts)
        node['as_special'] = true if texts.any? { |text| text.match?(AS_SPECIAL) }
        texts.each { |text| read_text(node, text) }
      end

      def read_text(node, text)
        variables(text).each { |name, definition| (node['variables'] ||= {})[name] = definition }
        node.merge!(uses(text))
      end

      def uses(text)
        # `includes effects such as the "once per combat" from Armored Floe` is about others
        if (match = USES.match(text.gsub(/"[^"]*"/, '')))
          per = PERIODS.fetch(match[:per].downcase)
          { 'uses' => match[:count].casecmp?('once') ? 1 : 2, 'uses_per' => per }
        elsif text.match?(NOT_AGAIN)
          { 'uses' => 1, 'uses_per' => 'three_turns' }
        elsif text.match?(FIRST_COMBAT)
          { 'uses' => 1, 'uses_per' => 'turn' }
        else
          {}
        end
      end

      # `if foe's Def > unit's Def, X = 10 + difference between Def stats × 2; otherwise, X = 10; max 30`
      def variables(text)
        return NoteTable.read(text) if NoteTable::TABLE.match?(text)
        return Dragonflowers.table(text) if Dragonflowers::TABLE.match?(text)

        result = {}
        last = nil
        Text.split_top_level(text, /; |\. (?=[A-Z])/).each do |part|
          part = part.delete_suffix('.')
          if (match = VARIABLE.match(part))
            last = match[:name]
            definition = result[last] ||= { 'cases' => [] }
            definition['cases'] << variable_case(match[:case], match[:expr])
          elsif last
            complete(result[last], part)
          end
        end
        result
      end

      # what follows the definition of a variable: its limits, or the case which replaces the others
      def complete(definition, part)
        if (match = TREATED_AS.match(part))
          definition['cases'].unshift(variable_case(match[:case], match[:n]))
        elsif part.match?(Values::LIMITS)
          limit(definition, Values.limits(part))
        elsif (match = CASE_LIMIT.match(part))
          limit_case(definition, match)
        end
      end

      # `if <condition>, X = ...; max 75; otherwise, X = ...; max 45`: each case has its own
      def limit(definition, limits)
        keys = limits.keys
        others = definition.slice(*keys)
        *previous, last = definition['cases'].map { |entry| entry['value'] }
        return definition.merge!(limits) if [definition, *previous].none? { |limited| limited.keys.intersect?(keys) }

        previous.each { |value| value.merge!(others) { |_, own, _| own } }
        last.merge!(limits)
        others.each_key { |key| definition.delete(key) }
      end

      # the same value, with another limit
      def limit_case(definition, match)
        value = definition['cases'].last['value'].except('max').merge(Values.limits(match[:limit]))
        definition['cases'].pop unless definition['cases'].last['if']
        definition['cases'] << (match[:case] ? { 'value' => value, 'if' => case_condition(match[:case]) } : { 'value' => value })
      end

      def variable_case(condition, expr)
        value = Values.parse(expr)
        if value['notes']
          value.merge!(value.delete('notes').grep(Values::LIMITS).map { |group| Values.limits(group) }.reduce({}, :merge))
        end
        entry = { 'value' => value }
        condition = condition&.strip&.delete_suffix(',')
        return entry if condition.nil? || condition == 'otherwise'
        return entry.merge('for' => Targets.parse(condition.delete_prefix('for '))) if condition.start_with?('for ')

        entry.merge('if' => case_condition(condition))
      end

      def case_condition(text)
        TURN_CASES.each do |pattern, builder|
          match = pattern.match(text)
          return builder.call(match) if match
        end
        Conditions.parse(text.sub(/\A(?:if|when)(?: |(?=【))/i, '').sub(/\Atransformed\z/, 'unit is transformed'))
      end

      # yields the hashes, and the arrays of hashes
      def each_node(node, &)
        case node
        when Array
          yield node if node.any?(Hash)
          node.each { |child| each_node(child, &) }
        when Hash
          yield node
          node.each_value { |child| each_node(child, &) }
        end
      end
    end
  end
end
