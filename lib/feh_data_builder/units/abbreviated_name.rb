# frozen_string_literal: true

module FehDataBuilder
  class Units
    # The short name of a hero, ex: `B!Ike`, `NY!Corrin(M)`.
    module AbbreviatedName
      BOTH_GENDERS = %w[Alear Byleth Corrin Eshmel Grima Kana Kris Morgan Robin Shez].freeze
      NAMES = { 'Black Knight' => 'BK' }.freeze

      # by `id_num`
      WHOLE = { 1235 => '35!Marth', 308 => 'Ad!Camilla', 309 => 'Ad!Corrin(M)', 310 => 'Ad!Corrin(F)' }.freeze
      SUFFIXES = {
        # the heroes with the same name: another weapon, another move type, another game
        209 => 'Tome', 225 => 'Cav', 234 => 'Sword', 235 => 'Green', 240 => 'Bow', 255 => 'Fly', 269 => 'Fly',
        136 => 'FE13', 527 => 'FE13', 596 => 'FE8', 797 => 'FE4', 795 => 'FE4', 434 => 'SoV', 667 => 'SoV',
        829 => 'SoV', 1419 => 'D',
        # adult Tiki, then young Azura and Tiki
        **[95, 146, 841, 950, 1351].to_h { |id| [id, 'A'] },
        **[312, 94, 267, 297, 571, 874, 1230, 372].to_h { |id| [id, 'Y'] },
      }.freeze

      KINDS = {
        'aided' => 'Ai', 'ascended' => 'As', 'attuned' => 'At', 'emblem' => 'E', 'rearmed' => 'R', 'entwined' => 'Et',
        'vista' => 'Vi',
      }.freeze
      # these are before `F!` and `B!`
      ELEMENTAL_KINDS = { 'chosen' => 'C', 'legendary' => 'L', 'mythic' => 'M' }.freeze
      # the theme replaces them
      PAIRS = { 'duo' => 'D', 'harmonized' => 'H' }.freeze
      THEMES = {
        'new_year' => 'NY', 'desert' => 'De', 'ilia' => 'I', 'dod' => 'V', 'spring' => 'Sp', 'kids' => 'Y',
        'summer' => 'Su', 'cheerleaders' => 'Che', 'halloween' => 'H', 'ninjas' => 'N', 'winter' => 'W',
        'dance' => 'Da', 'hs' => 'HSu', 'hostile_spring' => 'HSp', 'picnic' => 'Pic', 'pirates' => 'P', 'tea' => 'T',
        'thieves' => 'Th', 's12' => 'S12',
      }.freeze
      WEDDING = { 'M' => 'Gr', 'F' => 'Br' }.freeze
      # Fire Tribe, Wind Tribe, Ice Tribe, Ferox, Sacae
      NATIONS = { '2022' => 'FT', '2023' => 'WT', '2024' => 'IT', '2025' => 'Fe', '2026' => 'Sa' }.freeze

      module_function

      def call(hero)
        WHOLE.fetch(hero.person['id_num']) do
          [*prefixes(hero), "#{NAMES.fetch(hero.name, hero.name)}#{suffix(hero)}"].join('!')
        end
      end

      def prefixes(hero)
        guesses = hero.guesses
        [theme(guesses) || PAIRS[hero.kind], ELEMENTAL_KINDS[hero.kind], ('F' if guesses['is_fallen']),
         ('B' if guesses['is_brave']), KINDS[hero.kind],].compact
      end

      def theme(guesses)
        case guesses['theme']
        when 'wedding' then WEDDING.fetch(guesses['gender'].to_s[0], 'We')
        when 'nations' then NATIONS[guesses['release_date'][0, 4]]
        else THEMES[guesses['theme']]
        end
      end

      def suffix(hero)
        gender = hero.guesses['gender'].to_s[/\A[MF]/] if BOTH_GENDERS.include?(hero.name)
        [gender, SUFFIXES[hero.person['id_num']]].compact.map { |text| "(#{text})" }.join
      end
    end
  end
end
