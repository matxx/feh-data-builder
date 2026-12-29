# frozen_string_literal: true

module FehDataBuilder
  class Skills
    # Who can inherit a skill: `{ moves, weapons }`, each being `{ can_use: [...] }`, `{ can_not_use: [...] }` (the
    # shortest one) or `{ none: true }`.
    module Restrictions
      COLORS = Enemies::COLORS
      KINDS = %w[Bow Dagger Tome Breath Beast].freeze
      FAMILIES = KINDS.to_h { |kind| ["All #{kind}", COLORS.map { |color| "#{color} #{kind}" }] }.freeze
      # by color
      WEAPONS = %w[Sword Lance Axe Staff].zip(COLORS).flat_map do |own, color|
        [own, *KINDS].map { |kind| "#{color} #{kind}" }
      end.freeze
      GROUPS = {
        **COLORS.to_h { |color| [color, WEAPONS.select { |weapon| weapon.start_with?("#{color} ") }] },
        'All Melee' => ['Red Sword', 'Blue Lance', 'Green Axe'], **FAMILIES,
      }.freeze

      module_function

      def call(moves, weapons) = { 'moves' => of_moves(moves), 'weapons' => of_weapons(weapons) }

      # the type of a weapon: the one which can equip it, or all the colors of a family
      def family(weapons)
        FAMILIES.each { |name, family| return name if (family - weapons).empty? }
        raise ArgumentError, "no type for #{weapons}" unless weapons.one?

        weapons.first
      end

      def of_moves(moves)
        others = Enemies::MOVES - moves
        return { 'none' => true } if others.empty?

        others.one? ? { 'can_not_use' => others } : { 'can_use' => moves }
      end

      def of_weapons(weapons)
        others = WEAPONS - weapons
        return { 'none' => true } if others.empty?

        can_use = summary(weapons)
        can_not_use = summary(others)
        can_use.size <= can_not_use.size ? { 'can_use' => can_use } : { 'can_not_use' => can_not_use }
      end

      # the groups which are complete (a weapon can be in two of them), then the other weapons
      def summary(weapons)
        groups = GROUPS.select { |_, group| (group - weapons).empty? }
        groups.keys + ((WEAPONS & weapons) - groups.values.flatten)
      end
    end
  end
end
