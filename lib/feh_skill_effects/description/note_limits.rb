# frozen_string_literal: true

module FehSkillEffects
  module Description
    # What a note tells of the amount of its own effect:
    # - `deals damage = value of Def【Great Talent】 (max 9; excluding ...)`: a limit. In `(X = ...; max 5)` it is the
    #   limit of X, see NoteData;
    # - `reduces damage from foe's attacks by 15 (including area-of-effect Specials; ...)`: also counts for them.
    #
    # The note at the end of a clause is about its last effect, the one it follows, even when that one is not understood.
    module NoteLimits
      AOE = /\Aincluding (?:from )?area-of-effect Specials\z/
      DEFINITION = /\b[XYZ] = /

      module_function

      def call(node, texts)
        node = node['effects'].last if node['effects']
        parts = texts.flat_map { |text| text.split('; ').take_while { |part| !part.match?(DEFINITION) } }
        limit(amounts(node), parts.grep(Values::LIMITS))
        node['aoe'] = true if node['type'] == 'damage_reduction' && parts.any?(AOE)
      end

      def limit(amounts, parts)
        limits = parts.map { |part| Values.limits(part) }.reduce({}, :merge)
        amounts.each { |amount| amount.merge!(limits) { |_, own, _| own } }
      end

      def amounts(node)
        [node['value'], node['percent'], *Array(node['items']).map { |item| item['value'] }].grep(Hash)
      end
    end
  end
end
