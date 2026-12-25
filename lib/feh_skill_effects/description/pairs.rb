# frozen_string_literal: true

module FehSkillEffects
  module Description
    # The targets around the user of an Assist and its target: `allies within 2 spaces of both unit and target ally or
    # unit and targeting ally after movement` => `{ 'who' => 'allies', 'within' => 2, 'of' => 'unit_and_target' }`.
    #
    # The area is always the one after movement, and `target` is the other unit, whoever used the Assist.
    module Pairs
      WORDS = {
        / after movement\b/ => '', ' or unit and targeting ally' => '', /\bboth (?=unit and target)/ => '',
        /\btarget or targeting ally\b/ => 'target', /\btarget(?:ed)? ally\b/ => 'target', /\bnearest\b/ => 'closest',
      }.freeze
      INCLUDING = / \(including unit and (?:target|that ally)\)/
      CENTER = '(?<of>unit and target|target)'
      AREA = '(?:within (?<within>\d+) spaces of|within (?<rows>\d+) rows or \d+ columns centered on|' \
             "(?<cardinal>in cardinal directions of)) #{CENTER}".freeze
      GRAMMAR = [
        [/\Aunit and (?:target|that ally)\z/, ->(_) { { 'who' => 'unit_and_target' } }],
        [/\A(?:(?<include>unit, target,|target) and (?:to )?)?(?<who>allies|foes) #{AREA}\z/o, :area],
        [/\Aclosest foes (?:within (?<within>\d+) spaces )?(?:of|to) #{CENTER}(?: and (?:any )?foes? within (?<splash>\d+) spaces of those foes)?\z/o,
         ->(m) { { 'who' => 'nearest_foes', 'within' => m[:within]&.to_i, 'splash' => m[:splash]&.to_i, 'of' => of(m) }.compact },],
      ].freeze
      INCLUDED = { 'unit, target,' => 'unit_and_target', 'target' => 'target' }.freeze

      module_function

      # => a target, or nil
      def parse(text)
        return unless text.match?(/target|that ally/)

        plain = WORDS.reduce(text) { |result, (from, to)| result.gsub(from, to) }
        both = plain.match?(INCLUDING)
        plain = plain.sub(INCLUDING, '').strip
        target = read(plain)
        both && target ? target.merge('include' => 'unit_and_target') : target
      end

      def read(text)
        GRAMMAR.each do |pattern, builder|
          match = pattern.match(text)
          return builder == :area ? area(match) : builder.call(match) if match
        end
        nil
      end

      def area(match)
        { 'who' => match[:who], 'include' => INCLUDED[match[:include]], 'within' => match[:within]&.to_i,
          'rows' => match[:rows]&.to_i, 'columns' => match[:rows]&.to_i, 'cardinal' => match[:cardinal] && true,
          'of' => of(match), }.compact
      end

      def of(match)
        match[:of].tr(' ', '_')
      end
    end
  end
end
