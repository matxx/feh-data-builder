# frozen_string_literal: true

module FehDataBuilder
  # Build `constants.json`, the limits and the choices of the filters of feh-peeler, from the rows of the other files.
  class Constants
    SKILLS = %w[tier sp cd might range].freeze

    def initialize(units:, stats:, skills:, descriptions:)
      @units = units
      @stats = stats
      @skills = skills
      @descriptions = descriptions
    end

    def data
      { **SKILLS.to_h { |name| ["skills_max_#{name}", @skills.filter_map { |skill| skill[name] }.max] },
        'units_genders' => all(@units, 'gender'), 'games' => all(@units, 'games'),
        'keywords' => (all(@descriptions, 'base_keywords') + all(@descriptions, 'upgrade_keywords')).uniq.sort,
        'units_count' => @units.size, **Units::Stats::NAMES.map { |name| highest(name, "level40_#{name}", @stats) }
                                                           .inject(:merge), **highest('bst', 'bst', @units), }
    end

    private

    def all(rows, key) = rows.flat_map { |row| row[key] }.compact.uniq.sort

    # the value, and the heroes who have it
    def highest(name, key, rows)
      max = rows.map { |row| row[key] }.max
      { "units_max_#{name}" => max,
        "units_max_#{name}_ids" => rows.select { |row| row[key] == max }.map { |row| row['id'] }.sort, }
    end
  end
end
