# frozen_string_literal: true

module FehSkillEffects
  module Description
    # `grants Atk+5 to unit during combat, restores 7 HP to unit after combat, and also, if ..., unit attacks twice`:
    # `after combat` is only about the HP. The effects which cannot happen after a combat keep the scope `combat`.
    module Scopes
      ONLY_IN_COMBAT = %w[
        follow_up prevent_follow_up attacks_twice vantage foe_vantage desperation foe_desperation prevent_counter
        counter_any_range damage damage_reduction damage_cap special_damage special_charge dodge reflect_damage
        pierce_damage_reduction lower_def_res follow_up_threshold special_block next_attack_damage damage_taken
      ].freeze

      NEUTRALIZED_IN_COMBAT = /follow_up|counter|charge|reduction|miracle|\A(?:bonuses|penalties)\z/

      module_function

      def call(parsed)
        [*parsed['body'], *parsed['glossary'].values].each { |paragraph| walk(paragraph) }
        parsed
      end

      def walk(node)
        case node
        when Array then node.each { |child| walk(child) }
        when Hash
          keep_in_combat(node) if node['scope'] == 'after_combat'
          node.each_value { |child| walk(child) }
        end
      end

      def keep_in_combat(clause)
        nodes = Array(clause['effects']).select { |effect| in_combat?(effect) }
        nodes += Array(clause['also']).select { |also| Array(also['effects']).any? { |effect| in_combat?(effect) } }
        nodes.each { |node| node['scope'] ||= 'combat' }
      end

      def in_combat?(effect)
        ONLY_IN_COMBAT.include?(effect['type']) || (effect['type'] == 'cooldown_count' && effect.key?('before')) ||
          (effect['type'] == 'neutralize' && effect['what'].match?(NEUTRALIZED_IN_COMBAT))
      end
    end
  end
end
