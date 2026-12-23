# frozen_string_literal: true

module FehSkillEffects
  module Description
    # Give the granted and inflicted items their effect type (see docs/design.md), from the scope and the
    # context of the clause, which the grammar only knows once the whole sentence is read:
    # - `status`: a keyword status (【Null Follow-Up】, 【Guard】...);
    # - `stat_change`: an in-combat stat change (`during combat`, `before their first attack`);
    # - `bonus` / `penalty`: a visible bonus or penalty (`for 1 turn`, `through their next actions`, after combat);
    # - `permanent_stats`: the stats of a passive, an unconditional sentence without scope (`Grants HP+3.`).
    # A stat item with no scope in a conditional sentence is an in-combat change.
    module Typing
      VISIBLE = %w[next_action turn after_combat].freeze

      module_function

      def call(parsed)
        parsed['body'].each { |paragraph| walk(paragraph, nil, false) }
        parsed['glossary'].each_value { |definition| walk(definition, nil, false) }
        parsed
      end

      def walk(node, scope, conditional)
        case node
        when Array then node.each { |child| walk(child, scope, conditional) }
        when Hash then walk_node(node, node['scope'] || scope, conditional || node.key?('if') || node.key?('timing'))
        end
      end

      def walk_node(node, scope, conditional)
        type_items(node, scope, conditional) if %w[grant inflict].include?(node['type'])
        node.each_value { |child| walk(child, scope, conditional) }
      end

      def type_items(node, scope, conditional)
        node['items'].each do |item|
          item['type'] = if item['status'] then 'status'
                         elsif scope.nil? && !conditional then 'permanent_stats'
                         elsif VISIBLE.include?(scope) then node['type'] == 'grant' ? 'bonus' : 'penalty'
                         else 'stat_change'
                         end
        end
      end
    end
  end
end
