# frozen_string_literal: true

module FehSkillEffects
  module Description
    # What depends on the Dragonflowers used on a unit:
    # - `unit has been enhanced using Dragonflowers three or more times`: a condition;
    # - `number of times unit has been enhanced using Dragonflowers`: an amount;
    # - `grants bonus to Atk/Spd based on the number of times unit has been enhanced using Dragonflowers`: a bonus of X,
    #   and a note, or the next sentence, gives X: `five or more times grants +7, two or fewer times grants +4`.
    module Dragonflowers
      NUMBERS = %w[zero one two three four five six seven eight nine ten].freeze
      COUNT = /(?:the )?number of times (?:unit has been enhanced using Dragonflowers|Dragonflowers have been used on unit)/
      ROW = /(?<n>#{NUMBERS.join('|')})(?: or (?<than>more|fewer))? times? grants \+(?<value>\d+)(?:, max)?/i
      TABLE = /\A#{ROW}(?:(?:;|,)? (?:and )?#{ROW})+\.?\z/i
      OPERATORS = { 'more' => '≥', 'fewer' => '≤', nil => '=' }.freeze

      CONDITIONS = [
        [/\A(?:the )?unit has been enhanced using Dragonflowers (?<n>#{NUMBERS.join('|')}) or more times\z/,
         ->(m) { condition('≥', m[:n]) },],
      ].freeze
      TERMS = [[/\A#{COUNT}\z/, ->(_) { { 'dragonflowers' => 'unit' } }]].freeze
      EFFECTS = [
        [/\Agrants bonus to (?:unit's )?(?<stats>#{Vocabulary::STATS})(?<during> during combat)? based on #{COUNT}\z/i,
         lambda { |m|
           { 'type' => 'grant', 'items' => [{ 'stats' => Vocabulary.stats(m[:stats]), 'value' => 'X', 'type' => 'stat_change' }],
             'target' => { 'who' => 'unit' }, 'scope' => m[:during] && 'combat', }.compact
         },],
      ].freeze

      module_function

      def condition(operator, number)
        { 'type' => 'dragonflowers', 'who' => 'unit', 'op' => operator, 'value' => NUMBERS.index(number.downcase) }
      end

      # => { 'X' => { 'cases' => [{ 'if' => <condition>, 'value' => <value> }, ...] } }
      def table(text)
        cases = text.to_enum(:scan, ROW).map do
          row = Regexp.last_match
          { 'if' => condition(OPERATORS.fetch(row[:than]&.downcase), row[:n]),
            'value' => { 'expr' => row[:value], 'formula' => row[:value].to_i }, }
        end
        { 'X' => { 'cases' => cases } }
      end
    end
  end
end
