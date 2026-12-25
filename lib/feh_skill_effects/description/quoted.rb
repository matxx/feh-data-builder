# frozen_string_literal: true

module FehSkillEffects
  module Description
    # A status without a name, told by its effect: `grants "foe cannot make a follow-up attack" to unit`,
    # `inflicts status preventing counterattacks on foe`.
    #
    # => { 'effect' => <its text>, 'body' => [<sentence>, ...] }
    module Quoted
      QUOTED = /\A"(?<effect>[^"]+)"\z/
      NO_COUNTER = 'status preventing counterattacks'
      GRAVITY = /\A(?:status )?restrict(?:s|ing) movement to 1 space\z/
      NO_MIRACLE = /\Aa penalty that (?<effect>neutralizes non-Special "if foe would reduce unit's HP to 0, unit survives with 1 HP" effects)\z/
      # the quotes inside a quoted effect
      INNER = /(?<=\A|\s)'([^']+)'(?=[\s,.]|\z)/

      module_function

      def parse(text)
        return effect('Unit cannot counterattack') if text == NO_COUNTER
        return { 'status' => 'Gravity' } if text.match?(GRAVITY)

        if (match = NO_MIRACLE.match(text))
          node = { 'type' => 'neutralize', 'what' => 'unit_non_special_miracle' }
          return { 'effect' => match[:effect].sub(/\A./, &:upcase), 'body' => [{ 'effects' => [node] }] }
        end

        match = QUOTED.match(text)
        effect(match[:effect]) if match
      end

      def effect(text)
        text = text.strip.delete_suffix(',').gsub(INNER, '"\1"').sub(/\A./, &:upcase)
        { 'effect' => text, 'body' => Text.sentences(text).map { |sentence| Description.sentence(sentence) } }
      end
    end
  end
end
