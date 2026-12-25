# frozen_string_literal: true

module FehSkillEffects
  module Description
    # Give the granted and inflicted items their effect type (see docs/design.md), from the scope and the
    # context of the clause, which the grammar only knows once the whole sentence is read:
    # - `status`: a keyword status (【Null Follow-Up】, 【Guard】...);
    # - `permanent_stats`: the stats of a passive or a weapon: a sentence made only of grants or inflicts written
    #   without a target or on unit, and without condition or scope (`Grants HP+3, Spd/Def+1.`, `Inflicts Spd-5.`).
    #   An inflicted one lowers the stats of unit itself. The `stats` effects of such sentences are passive stats
    #   too; elsewhere they become in-combat grants;
    # - `bonus` / `penalty`: a visible bonus or penalty (`for 1 turn`, `through their next actions`, after combat);
    # - `stat_change`: any other stat change, in combat.
    module Typing
      VISIBLE = %w[next_action turn after_combat].freeze
      NAMED = %w[effect status].freeze
      # conditions met outside combat: their stat changes are visible, even without `for 1 turn`
      ASSISTS = %w[assist_used refresh_used staff_heal].freeze
      CLAUSE_KEYS = %w[if timing for also scope gain style].freeze

      module_function

      def call(parsed)
        parsed['body'].each { |paragraph| walk(paragraph, nil, false) }
        parsed['glossary'].each_value { |definition| walk(definition, nil, false) }
        parsed
      end

      # `inside`: under a clause, where no sentence of its own starts
      def walk(node, scope, inside, permanent: false)
        case node
        when Array then node.each { |child| walk(child, scope, inside, permanent:) }
        when Hash then walk_node(node, scope, inside, permanent)
        end
      end

      def walk_node(node, scope, inside, permanent)
        scope = scope(node, scope)
        if node.key?('effects')
          permanent = !inside && permanent?(node)
          inside = true
        end
        type_node(node, scope, permanent)
        node.each do |key, child|
          # the sentences of a Style or of a skill given to allies start again
          walk(child, scope, inside && !%w[body skill].include?(key), permanent:)
        end
      end

      def scope(node, outer)
        node['scope'] || node.dig('target', 'scope') || outer || ('turn' if assist?(node['if']))
      end

      def assist?(condition)
        return false unless condition

        ASSISTS.include?(condition['type']) || Array(condition['all']).any? { |part| assist?(part) }
      end

      def type_node(node, scope, permanent)
        to_stat_change(node) if node['type'] == 'stats' && !permanent
        type_items(node, scope, permanent) if %w[grant inflict].include?(node['type'])
        node.delete('implicit')
      end

      def permanent?(clause)
        return false if CLAUSE_KEYS.any? { |key| clause.key?(key) }
        return false if JSON.generate(clause).include?('during combat')

        clause['effects'].all? { |effect| passive_effect?(effect) }
      end

      # written without a target, or on unit itself (`Grants Def+5 and inflicts Spd-8 on unit.`)
      def passive_effect?(effect)
        return false if effect.key?('scope')
        return true if effect['type'] == 'stats'

        %w[grant inflict].include?(effect['type']) && (effect['implicit'] || effect.dig('target', 'who') == 'unit')
      end

      # `Grants Atk+4 during combat`: the grammar reads it like a passive's stats
      def to_stat_change(node)
        item = { 'stats' => node.delete('stats'), 'value' => node.delete('value') }
        node.merge!('type' => 'grant', 'items' => [item], 'target' => { 'who' => 'unit' })
      end

      def type_items(node, scope, permanent)
        node['target'] = { 'who' => 'unit' } if permanent
        node['items'].each do |item|
          item['type'] = NAMED.find { |key| item.key?(key) } || stats_type(node, scope, permanent)
        end
      end

      def stats_type(node, scope, permanent)
        return 'permanent_stats' if permanent
        return 'stat_change' unless VISIBLE.include?(scope)

        node['type'] == 'grant' ? 'bonus' : 'penalty'
      end
    end
  end
end
