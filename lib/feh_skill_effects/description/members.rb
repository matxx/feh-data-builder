# frozen_string_literal: true

module FehSkillEffects
  module Description
    # The words of a clause about each unit of a group: `unit or ally`, `unit's or ally's` ("For unit and allies
    # within 2 spaces, ..."), `ally deals` ("For allies within 2 spaces, ..."). The grammars only know `unit`: read the
    # text again with it, then name the member: `unit_or_ally` or `ally`.
    module Members
      BOTH = {
        "unit's and foe's or ally's and foe's" => "unit's and foe's", "unit's or ally's" => "unit's",
        "unit or ally's" => "unit's", 'unit or ally' => 'unit',
      }.freeze
      ALLY = /\Aally(?='s | deals| makes| attacks| cannot| can| survives)/

      module_function

      # `node`: what the grammar understood without the words of the group
      def retry(text, node)
        return node if node && node['type'] != 'text'

        own, name = as_unit(text)
        found = yield(own) if own != text
        found && found['type'] != 'text' ? rename(found, name) : node
      end

      # => [the text about `unit`, the name of the member]
      def as_unit(text)
        both = text.gsub(Regexp.union(BOTH.keys), BOTH)
        both == text ? [text.sub(ALLY, 'unit'), 'ally'] : [both, 'unit_or_ally']
      end

      def rename(node, name)
        case node
        when Array then node.map { |child| rename(child, name) }
        when Hash then node.to_h { |key, child| [key, %w[who of other].include?(key) && child == 'unit' ? name : rename(child, name)] }
        else node
        end
      end
    end
  end
end
