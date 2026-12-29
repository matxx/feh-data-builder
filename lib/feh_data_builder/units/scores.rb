# frozen_string_literal: true

module FehDataBuilder
  class Units
    # The scores of a hero in the arena, with 5 stars, level 40 and all its merges: https://imgur.com/NycQzxt
    module Scores
      # the most expensive inheritable skills by category (weapon, assist, special, A, B, C, seal)
      # 350: the refined arcane weapons
      MAX_SP = { 0 => 350, 1 => 400, 2 => 500, 3 => 300, 4 => 400, 5 => 300, 7 => 300 }.freeze
      TEAM = 150
      RARITY = 55
      LEVEL = 93
      MERGES = 10
      # the A skills "Duel"
      DUEL = 180
      DUEL_LEGENDARY = 175

      module_function

      def call(hero)
        sp = max_sp(hero)
        { **effect(hero), 'max_score' => 2 * (TEAM + points(hero, sp)), 'skills_max_sp' => sp }
      end

      def effect(hero)
        return { 'duel_score' => hero.score_bst } if hero.kind?('duo')
        return {} if hero.score_bst.zero?

        { 'legendary' => { 'duel_score' => hero.score_bst }, 'chosen' => { 'clash_score' => hero.score_bst } }
          .fetch(hero.kind, {})
      end

      def points(hero, max_sp) = RARITY + LEVEL + (merges(hero) * 2) + (max_sp / 100) + (max_bst(hero) / 5)

      # the heroes of the story can not be merged
      def merges(hero) = hero.story? ? 0 : MERGES

      def max_bst(hero)
        merged = merges(hero).zero? ? 0 : (hero.stats.superboon? ? 4 : 3) # rubocop:disable Style/NestedTernaryOperator
        [hero.stats.level40['bst'] + merged, *effect(hero).values, duel(hero)].compact.max
      end

      def duel(hero)
        return if hero.move_type == 'Armored'

        hero.kind?('legendary', 'mythic') ? DUEL_LEGENDARY : DUEL
      end

      def max_sp(hero)
        known = hero.skills_sp
        MAX_SP.sum { |category, sp| [sp, known.fetch(category, 0)].max }
      end
    end
  end
end
