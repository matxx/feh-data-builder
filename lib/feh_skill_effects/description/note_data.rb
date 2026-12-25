# frozen_string_literal: true

module FehSkillEffects
  module Description
    # Read the data that the parenthesized notes hold, and set it on the node that owns them:
    # - `variables`: the definitions of `X`, `Y`, `Z`:
    #   `{ 'X' => { 'cases' => [{ 'for' => <target>, 'value' => <value> }, ...], 'max' => 14 } }`;
    #   a case has `if` (a condition), `for` (a target) or nothing (`otherwise`, or the only case);
    # - `uses` and `uses_per`: `once per combat` => 1, 'combat'; `twice per turn` => 2, 'turn'.
    # The notes stay as they are, for display.
    module NoteData
      VARIABLE = /\A(?:(?<case>.+?),? )?(?<name>[XYZ]) = (?<expr>.+)\z/
      USES = /\b(?<count>once|twice) per (?<per>combat|turn)\b/
      TURN_CASES = {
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
        GreatTalent.call(parsed)
        parsed
      end

      # A variable defined in the note of one effect is used by the other effects of the sentence
      # (`unit deals +X damage (X = 20% of unit's Spd), reduces damage from foe's first attack by X`).
      def hoist(clause)
        found = {}
        each_node(clause) { |node| found.merge!(node['variables']) if node.is_a?(Hash) && node['variables'] }
        clause['variables'] = found.merge(clause['variables'] || {}) if found.any?
      end

      # `Grants Atk+X to unit. (X = ...)`: a sentence made of a note defines the variables of the one before it
      def lend_to_previous(sentences)
        sentences.each_cons(2) do |previous, sentence|
          next unless previous.is_a?(Hash) && sentence.is_a?(Hash) && sentence['variables']
          next if sentence.key?('effects')

          previous['variables'] = sentence['variables'].merge(previous['variables'] || {})
        end
      end

      def read(node)
        texts = node['notes'].filter_map { |note| note.is_a?(String) ? note : note['text'] }
        NoteLimits.call(node, texts)
        texts.each do |text|
          variables(text).each { |name, definition| (node['variables'] ||= {})[name] = definition }
          if (match = USES.match(text))
            node['uses'] = match[:count] == 'once' ? 1 : 2
            node['uses_per'] = match[:per]
          end
        end
      end

      # `calculates X based on number of allies adjacent to unit: 0 allies grants +10; 1 ally grants +8; ...`
      TABLE = /\Acalculates (?<name>[XYZ]) based on (?:the )?number of (?<what>[^:]+): (?<rows>[^.]+)/i
      TABLE_ROW = /\A(?<op>[≥≤])?(?<n>\d+)(?: [a-z ]+?)? grants \+(?<value>\d+)\z/

      # `if foe's Def > unit's Def, X = 10 + difference between Def stats × 2; otherwise, X = 10; max 30`
      def variables(text)
        return table(TABLE.match(text)) if TABLE.match?(text)

        result = {}
        last = nil
        Text.split_top_level(text, /; |\. (?=[A-Z])/).each do |part|
          if (match = VARIABLE.match(part))
            last = match[:name]
            definition = result[last] ||= { 'cases' => [] }
            definition['cases'] << variable_case(match[:case], match[:expr].delete_suffix('.'))
          elsif last && part.match?(Values::LIMITS)
            result[last].merge!(Values.limits(part))
          end
        end
        result
      end

      # => { 'X' => { 'count' => { 'who' => 'allies', 'within' => 1 }, 'cases' => [{ 'if' => { 'op' => '=', 'value' => 0 },
      #    'value' => 10 }, ...] } }; the condition compares the count
      def table(match)
        rows = match[:rows].split('; ').map { |row| TABLE_ROW.match(row.strip) }
        return {} if rows.any?(&:nil?)

        cases = rows.map do |row|
          { 'if' => { 'op' => row[:op] || '=', 'value' => row[:n].to_i },
            'value' => { 'expr' => row[:value], 'formula' => row[:value].to_i }, }
        end
        { match[:name] => { 'count' => Targets.parse(match[:what]), 'cases' => cases } }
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
