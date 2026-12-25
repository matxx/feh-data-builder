# frozen_string_literal: true

module FehSkillEffects
  module Description
    # A computed amount: `number of foes within 2 spaces of unit × 3, + 5 (max 14)`.
    #
    # => { 'expr' => 'number of foes within 2 spaces of unit × 3, + 5', 'max' => 14,
    #      'formula' => { 'count' => { 'who' => 'foes', 'within' => 2 }, 'times' => 3, 'plus' => 5 } }
    #
    # `formula` is present when the expression is understood. Its terms:
    # - an integer;
    # - `{ 'variable' => 'X' }`, defined in the `variables` of the clause;
    # - `{ 'percent' => 20, 'of' => 'unit', 'stat' => 'atk' }`;
    # - `{ 'count' => <target> }`: the number of units;
    # - `{ 'difference' => 'def' }`: the difference between the Def of unit and foe;
    # - `{ 'total' => 'unit_bonuses' | 'foe_penalties' }`: the sum of unit's bonuses or of foe's penalties;
    # or `{ 'term' => <term>, 'times' => 3, 'plus' => 5 }`: the term times 3, plus 5.
    module Values
      STAT = '(?<stat>HP|Atk|Spd|Def|Res)'
      LIMITS = /\A(?:(?:max|min):? \d+%?(?:[;,] )?)+\.?\z/

      module_function

      def parse(text)
        expr, groups = Text.strip_trailing_groups(text.strip)
        node = { 'expr' => expr.delete_suffix(',') }
        groups.each do |group|
          if group.match?(LIMITS)
            node.merge!(limits(group))
          else
            (node['notes'] ||= []) << group
          end
        end
        formula = formula(node['expr'])
        node['formula'] = formula if formula
        node
      end

      # `max 9; min 0` => { 'max' => 9, 'min' => 0 }
      def limits(text)
        text.scan(/(max|min):? (\d+)/).to_h { |kind, value| [kind, value.to_i] }
      end

      # => a term, or a hash with `times` and `plus`; nil when not understood
      def formula(text)
        text = text.strip.delete_suffix(',').delete_suffix('.')
        if (match = /\A(?<rest>.+?),? \+ (?<plus>\d+)\z/.match(text))
          inner = formula(match[:rest])
          return inner && combine(inner, 'plus' => match[:plus].to_i)
        end
        if (match = /\A(?<plus>\d+) \+ (?<rest>.+)\z/.match(text))
          inner = formula(match[:rest])
          return inner && combine(inner, 'plus' => match[:plus].to_i)
        end
        if (match = /\A(?<rest>.+?) × (?<times>\d+)\z/.match(text))
          inner = formula(match[:rest])
          return inner && combine(inner, 'times' => match[:times].to_i)
        end
        term(text)
      end

      # => { 'term' => ..., 'times' => n, 'plus' => n }
      def combine(inner, operation)
        inner = { 'term' => inner } unless inner.is_a?(Hash) && inner.key?('term')
        return { 'term' => inner }.merge(operation) if operation.key?('times') && inner.key?('plus')

        inner.merge(operation) { |_key, old, new| old + new }
      end

      def term(text)
        case text
        when /\A\d+\z/ then text.to_i
        when /\A[XYZ]\z/ then { 'variable' => text }
        when /\A(?<n>\d+)% of (?<who>unit|foe|target|ally)'s #{STAT}(?: at start of combat)?\z/o
          match = ::Regexp.last_match
          { 'percent' => match[:n].to_i, 'of' => match[:who], 'stat' => Vocabulary.stats(match[:stat]).first }
        when /\Adifference between #{STAT} stats\z/o
          { 'difference' => Vocabulary.stats(::Regexp.last_match(:stat)).first }
        when /\A(?:the )?number of (?<targets>.+)\z/
          count = Targets.parse(::Regexp.last_match(:targets))
          { 'count' => count } unless count['who'] == 'text'
        end
      end
    end
  end
end
