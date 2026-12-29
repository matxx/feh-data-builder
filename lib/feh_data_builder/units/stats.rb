# frozen_string_literal: true

module FehDataBuilder
  class Units
    # The stats of a hero with 5 stars, at level 1 and 40.
    class Stats
      NAMES = %w[hp atk spd def res].freeze
      # of 3 stars. One more level of growth changes the stat by 4 instead of 3:
      # https://feheroes.fandom.com/wiki/Superassets_and_Superflaws
      SUPERBOONS = [25, 45, 70, 90].freeze
      SUPERBANES = [30, 50, 75, 95].freeze

      def initialize(person)
        @person = person
      end

      # the base stats are those of 3 stars
      def level1 = @level1 ||= @person['base_stats'].slice(*NAMES).transform_values { |value| value + 1 }
      def growth_rates = @person['growth_rates'].slice(*NAMES)
      def superboon? = growth_rates.values.intersect?(SUPERBOONS)

      # https://feheroes.fandom.com/wiki/Stat_growth
      def level40
        @level40 ||= begin
          stats = level1.to_h { |name, value| [name, value + (39 * (growth_rates[name] * 114 / 100) / 100)] }
          stats.merge('bst' => stats.values.sum)
        end
      end

      def to_h
        ivs = growth_rates.transform_values { |rate| iv(rate) }
        prefixed('level1', level1)
          .merge(prefixed('growth_rate', growth_rates), { 'bv_id' => @person['base_vector_id'] },
                 prefixed('level40', level40), prefixed('iv', ivs),)
      end

      private

      def prefixed(prefix, stats) = NAMES.to_h { |name| ["#{prefix}_#{name}", stats[name]] }

      def iv(rate)
        return 'bane' if SUPERBANES.include?(rate)

        'boon' if SUPERBOONS.include?(rate)
      end
    end
  end
end
