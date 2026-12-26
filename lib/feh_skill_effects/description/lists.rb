# frozen_string_literal: true

module FehSkillEffects
  module Description
    # Lists of effects behind one condition, written one sentence at a time:
    # - `When <condition>, triggers the following: A; at start of turn, B; C.` => `When <condition>, A. At start of turn,
    #   if <condition>, B. When <condition>, C.`;
    # - `If <condition>, triggers the following effects depending on unit's equipped Special: if unit has ..., A; if unit
    #   has ..., B.` => `If <condition>, if unit has ..., A. If <condition>, if unit has ..., B.`
    module Lists
      # `; ` and `. ` inside parentheses are not the ones of the list
      REST = '(?<list>(?:\([^()]*(?:\([^()]*\)[^()]*)*\)|[^.()]|\.(?!\s|\z))+)'
      FOLLOWING = /(?<if>If|When) (?<condition>[^.:]+?), triggers the following: (?=(?:grants|enables|unit) )#{REST}/o
      DEPENDING = /If (?<condition>[^.:]+?), triggers the following effects depending on unit's equipped Special:\s(?=if )#{REST}/io
      TIMING = /\A(?<timing>at start of turn(?:,? and after unit acts \([^)]*\))?), /
      BEFORE_SPECIAL = / to unit before Special triggers before combat/

      module_function

      def normalize(text)
        text = text.gsub(FOLLOWING) { following(::Regexp.last_match) }
        text.gsub(DEPENDING) { depending(::Regexp.last_match) }
      end

      def following(match)
        parts(match).map do |part|
          timing = TIMING.match(part)
          next "#{timing[:timing].sub('at', 'At')}, if #{match[:condition]}, #{timing.post_match}" if timing

          "#{match[:if]} #{match[:condition]}, #{part}"
        end.join('. ')
      end

      def depending(match)
        parts(match).map { |part| "If #{match[:condition]}, #{part.sub(/\AIf/, 'if')}" }.join('. ')
      end

      def parts(match)
        Text.split_top_level(match[:list], /; /)
      end
    end
  end
end
