# frozen_string_literal: true

module FehDataBuilder
  module Description
    # `("first attack" normally means only the first strike; for effects that grant "unit attacks twice," it means the
    # first and second strikes)`: for all the reductions of `foe's first attack` of the text which says it
    # => `both_strikes` on each of them. A status tells it for itself, not for the skill which grants it.
    module FirstAttack
      BOTH = /for effects that grant "unit attacks twice," it means the first and second strikes/

      module_function

      def call(parsed)
        [parsed['body'], *parsed['glossary'].values].each { |part| mark(part) }
      end

      def mark(part)
        nodes = []
        NoteData.each_node(part) { |node| nodes << node if node.is_a?(Hash) }
        return unless nodes.any? { |node| BOTH.match?(node['text'].to_s) }

        firsts = nodes.select { |node| node.values_at('type', 'strikes') == %w[damage_reduction first] }
        firsts.each { |node| node['both_strikes'] = true }
      end
    end
  end
end
