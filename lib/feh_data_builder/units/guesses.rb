# frozen_string_literal: true

module FehDataBuilder
  class Units
    # What the game does not tell about a hero, deduced from its record and from those of the same update.
    # The older heroes are in files merged by the game: most of them have no release date.
    class Guesses
      # a seasonal costume ends with its year, ex: `ch51_13_Michaela_F_NewYear26`
      # (but neither `ch00_71_Jomun_F_Legend01` nor `ch17_02_Edelgardr_F_ELECTION026`)
      SEASONAL = /[A-Za-z](?:1[7-9]|[2-9]\d)\z/
      BRAVE = /_ELECTION/
      # ex: `ch17_03_Dimitri_M_Dark04`
      FALLEN = /_Dark/
      # the genders of two heroes are together, ex: `ch10_00_Arum_MF_Pair`
      GENDER = /_([FMN]{1,2})_/
      PAIRS = [2, 3].freeze

      # updates: the heroes of each update
      def initialize(updates)
        @updates = updates.flat_map { |persons| persons.map { |person| [person['id_tag'], persons] } }.to_h
      end

      def call(person)
        folder = person['face_folder'].to_s
        date = release_date(person)
        flags = { 'is_brave' => folder.match?(BRAVE), 'is_fallen' => folder.match?(FALLEN),
                  'is_special' => special?(person), }.select { |_, value| value }
        { 'theme' => (Theme.for(date) if date && flags['is_special']), 'gender' => folder[GENDER, 1], **flags,
          'release_date' => date, }.compact
      end

      private

      # `timestamp` is one month after the release, only for the heroes who join a summoning pool:
      # the others come with those of the same update (one day later for the Grand Hero Battles)
      def release_date(person)
        return month_before(person['timestamp']) if person['timestamp']

        dates = siblings(person).filter_map { |other| other['timestamp'] }.uniq
        month_before(dates.first) if dates.one?
      end

      def month_before(timestamp) = Date.iso8601(timestamp[0, 10]).prev_month.iso8601

      # the folder of the duo and harmonized heroes has no year
      def special?(person)
        return costume?(person) unless PAIRS.include?(person.dig('legendary', 'kind'))

        siblings(person).any? { |other| costume?(other) }
      end

      def costume?(person) = person['face_folder'].to_s.match?(SEASONAL)
      def siblings(person) = @updates.fetch(person['id_tag'], [])
    end
  end
end
