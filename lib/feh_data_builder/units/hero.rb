# frozen_string_literal: true

module FehDataBuilder
  class Units
    # A hero: its record in `SRPG/Person`, read as in `units.json`.
    class Hero
      # `origins` has the bit of each of its games, `series` is the index of the main one
      GAMES = [
        'Fire Emblem Heroes', 'Fire Emblem: Mystery of the Emblem', 'Fire Emblem Echoes: Shadows of Valentia',
        'Fire Emblem: Genealogy of the Holy War', 'Fire Emblem: Thracia 776', 'Fire Emblem: The Binding Blade',
        'Fire Emblem: The Blazing Blade', 'Fire Emblem: The Sacred Stones', 'Fire Emblem: Path of Radiance',
        'Fire Emblem: Radiant Dawn', 'Fire Emblem Awakening', 'Fire Emblem Fates', 'Fire Emblem: Three Houses',
        'Tokyo Mirage Sessions ♯FE Encore', 'Fire Emblem Engage', 'Fire Emblem Shadows',
        "Fire Emblem: Fortune's Weave",
      ].freeze
      ELEMENTS = [nil, 'Fire', 'Water', 'Wind', 'Earth', 'Light', 'Dark', 'Astra', 'Anima'].freeze
      MYTHIC_ELEMENTS = %w[Light Dark Astra Anima].freeze
      # `legendary.kind`, which is 1 for both the legendary and the mythic heroes
      KINDS = {
        2 => 'duo', 3 => 'harmonized', 4 => 'ascended', 5 => 'rearmed', 6 => 'attuned', 7 => 'emblem', 8 => 'aided',
        9 => 'entwined', 10 => 'chosen', 11 => 'vista',
      }.freeze
      # these early rewards were released after the version which has them
      VERSIONS = {
        'PID_ウルスラ' => '1.1', 'PID_ミシェイル' => '1.1', 'PID_ナバール' => '1.1', 'PID_ゼフィール' => '1.2',
        'PID_マークス' => '1.2', 'PID_カミュ' => '1.3', 'PID_クレーベ' => '1.6', 'PID_年明けカムイ男' => '2.1',
      }.freeze
      # then those to learn
      EQUIPPED_SLOTS = 7
      IMAGES = 'https://data.feh-peeler.com/assets/high/Common/Face'
      ARTS = { 'a' => 'Face', 'b' => 'BtlFace', 'c' => 'BtlFace_C', 'd' => 'BtlFace_D' }.freeze

      attr_reader :person, :guesses

      def initialize(person, messages:, skills:, guesses:, resplendent:)
        @person = person
        @messages = messages
        @records = skills
        @guesses = guesses.call(person)
        @resplendent = resplendent
      end

      def id = IDS.fetch(tag, tag)
      def name = @messages.fetch("M#{tag}")
      def title = @messages.fetch("M#{tag.sub('PID_', 'PID_HONOR_')}")
      # as in `Updates`
      def game_name = "#{name}: #{title}"
      def full_name = game_name.tr('’', "'")
      def names = { 'name' => name, 'title' => title, 'full_name' => full_name }

      def move_type = Enemies::MOVES.fetch(person['move_type'])
      def kind = KINDS[special['kind']] || (mythic_or_legendary if special['kind'] == 1)
      def kind?(*kinds) = kinds.include?(kind)
      def story? = person['permanent_hero']
      # the stats its duo, legendary or chosen effect gives it for the scores of the arena
      def score_bst = special['bst'].to_i

      # the record which describes its duo, harmonized or emblem skill
      def custom_skill = special['duo_skill_id']

      # what the game tells
      def record
        { 'move_type' => move_type, 'weapon_type' => Enemies::WEAPONS.fetch(person['weapon_type']), 'games' => games,
          'id_int' => person['id_num'], 'origin' => format('%<series>02d%<sort_value>010d', **sort_keys),
          'book' => [person['version_num'] / 100, 1].max, 'max_df' => person['dragonflowers']['max_count'], }
      end

      def kinds
        { 'has_respl' => @resplendent, 'is_story' => story?, 'is_refresher' => person['refresher'],
          "is_#{kind}" => !kind.nil?, }.select { |_, value| value }
                                       .merge('element' => (element if kind?('legendary', 'mythic', 'chosen')),
                                              'mythic_icon' => (mythic_icon if kind?('mythic')),)
      end

      def version = VERSIONS.fetch(tag) { person['version_num'].divmod(100).join('.') }

      def portrait = image('Face_FC')

      def arts
        res = ARTS.to_h { |key, file| ["art_#{key}", image(file)] }
        res.merge!(ARTS.to_h { |key, file| ["art_resp_#{key}", image(file, 'EX01')] }) if @resplendent
        res
      end

      def stats = @stats ||= Stats.new(person)

      # { skill id => { 'default', 'unlock' } }: the lowest rarities where it is equipped (0 if never) and available
      def skills
        @skills ||= begin
          unlock = lowest_rarities(person['skills'])
          equipped = lowest_rarities(person['skills'].map { |slots| slots.first(EQUIPPED_SLOTS) })
          unlock.to_h { |id, rarity| [id, { 'default' => equipped.fetch(id, 0), 'unlock' => rarity }] }
        end
      end

      # the highest cost of the skills it knows, by category
      def skills_sp
        known = skills.keys.map { |id| @records.fetch(id) }
        known.group_by { |skill| skill['category'] }
             .transform_values { |list| list.map { |skill| skill['sp_cost'] }.max }
      end

      private

      # rarities: the skills of each one
      def lowest_rarities(rarities)
        rarities.each.with_index(1).with_object({}) do |(ids, rarity), lowest|
          ids.compact.each { |id| lowest[id] ||= rarity }
        end
      end

      def tag = person['id_tag']
      def special = person['legendary'] || {}
      def element = ELEMENTS.fetch(special['element'])
      def mythic_or_legendary = MYTHIC_ELEMENTS.include?(element) ? 'mythic' : 'legendary'
      def sort_keys = { series: person['series'], sort_value: person['sort_value'] }

      # the row of its icon on the sprite sheet of the game: the more extra effects, the higher
      def mythic_icon
        return 3 if special['ae_reinforcement']

        special['ae_extra'] ? 2 : 1
      end

      # the main one first
      def games
        indexes = (0...person['origins'].bit_length).select { |index| person['origins'][index] == 1 }
        indexes.sort_by { |index| [index == person['series'] ? 0 : 1, index] }.map { |index| GAMES.fetch(index) }
      end

      def image(file, suffix = nil) = "#{IMAGES}/#{person['face_folder']}#{suffix}/#{file}.png"
    end
  end
end
