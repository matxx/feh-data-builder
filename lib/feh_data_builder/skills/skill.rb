# frozen_string_literal: true

module FehDataBuilder
  class Skills
    # A skill: its record in `SRPG/Skill`, read as in `skills.json`.
    class Skill
      # (and 10: the captain skills)
      CATEGORIES = Maps::SLOTS
      # the refines of stats: Atk, Spd, Def and Res. The others have an effect.
      STATS_REFINES = (101..104)
      # both an effect and stats, for enemies only, ex: `SID_魔器・聖杖ラトナ_神_RES`
      EFFECT_AND_STATS = /_[^_]_[A-Z]{3}\z/
      STAFF = 'Colorless Staff'
      # six records are named "Falchion", for three different weapons
      NAMES = {
        'SID_ファルシオン' => 'Falchion (Mystery)', 'SID_ファルシオン外伝' => 'Falchion (Gaiden)',
        'SID_ファルシオン覚醒' => 'Falchion (Awakening)',
      }.freeze
      # by bits of `wep_effective`, the largest group first
      EFFECTIVE_WEAPONS = {
        0b111111111111111111111111 => 'all', 0b111 => 'melee', 0b111100000000000 => 'magic',
        0b11110000000000000000 => 'dragon', 0b111100000000000000000000 => 'beast', 0b1000000 => 'colorless bow',
      }.freeze
      # the `ability_id` of the Specials which are effective against all: they have no `wep_effective`
      EFFECTIVE_AGAINST_ALL = 383
      # the one of the area-of-effect Specials
      AREA_OF_EFFECT = 12

      attr_reader :record

      def initialize(record, messages:, seal: false)
        @record = record
        @messages = messages
        @seal = seal
      end

      def to_seal = self.class.new(record, messages: @messages, seal: true)
      def seal? = @seal

      def tag = record['id_tag']
      def id = seal? ? self.class.seal_id(tag) : tag
      def self.seal_id(tag) = "S#{tag}"
      def base_id = record['refine_base']
      # the record which describes what a refine adds
      def effect_tag = record['refine_id']
      def description_key = record['desc_id']
      def prerequisites = record['prerequisites'].compact.map { |tag| seal? ? self.class.seal_id(tag) : tag }

      def game_name = @messages[record['name_id']]
      def name = NAMES.fetch(base_id || tag, game_name)
      def category = seal? ? 'sacredseal' : CATEGORIES[record['category']]
      def weapon? = category == 'weapon'
      def sp = record['sp_cost']

      def enemy_only? = record['enemy_only']
      def exclusive? = record['exclusive'] || effect_refine?
      def inheritable? = !record['exclusive'] && !enemy_only? && !game_name.nil?
      # what a hero can have: not the captain skills, nor the refines of stats
      def playable? = CATEGORIES.first(7).include?(category) && !enemy_only? && (base_id.nil? || effect_refine?)

      def to_h
        { 'id' => id, 'base_id' => base_id, 'name' => name, 'category' => category, 'icon_id' => record['icon_id'],
          **flags, **numbers, **equipment, 'refine_kind' => refine_kind, 'eff' => effective, }.compact
      end

      private

      def flags = { 'is_prf' => exclusive? || nil, 'is_arcane' => record['arcane_weapon'] || nil }

      def equipment
        { 'weapon_type' => (Restrictions.family(weapons) if weapon?),
          'restrictions' => (Restrictions.call(moves, weapons) unless exclusive?), }
      end

      def effect_refine?
        !base_id.nil? && !STATS_REFINES.cover?(record['refine_sort_id']) && !tag.match?(EFFECT_AND_STATS)
      end

      def numbers
        { 'sp' => (sp unless category == 'passivex'),
          'range' => (record['range'] if record['range'].positive?),
          'might' => (record['might'] if weapon?),
          'cd' => (record['cooldown_count'] if category == 'special'),
          'area_shape' => area_shape, }
      end

      # the number the game gives to the spaces an area-of-effect Special hits: the second parameter of the ability
      def area_shape
        record['skill_params']['atk'] if category == 'special' && record['ability_id'] == AREA_OF_EFFECT
      end

      # the staves have two
      def refine_kind
        return unless effect_refine?

        weapons == [STAFF] && record['refine_sort_id'] == 2 ? 'skill2' : 'skill1'
      end

      def weapons = names(record['wep_equip'], Enemies::WEAPONS)
      def moves = names(record['mov_equip'], Enemies::MOVES)
      def names(mask, list) = list.select.with_index { |_, index| mask[index] == 1 }

      def effective
        return ['all'] if record['ability_id'] == EFFECTIVE_AGAINST_ALL

        left = record['wep_effective']
        groups = EFFECTIVE_WEAPONS.select { |mask, _| left.allbits?(mask) && (left &= ~mask) }.values
        [*groups, *names(record['mov_effective'], Enemies::MOVES).map(&:downcase)].then { |all| all unless all.empty? }
      end
    end
  end
end
