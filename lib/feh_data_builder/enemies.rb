# frozen_string_literal: true

module FehDataBuilder
  # Build `enemies.json`, what the maps have and no hero has:
  # - `units`: `id`, `full_name`, `move_type` and `weapon_type`, written as those of the heroes in feh-data;
  # - `skills`: `id`, `name`, `category`, `might`, `range`, `cd`, as in the `skills.json` of feh-data, and `stats` for a
  #   weapon refined for stats: those it gives, which its description does not tell (its `might` is the refined one).
  class Enemies
    MOVES = %w[Infantry Armored Cavalry Flying].freeze
    COLORS = %w[Red Blue Green Colorless].freeze
    WEAPONS = [
      'Red Sword', 'Blue Lance', 'Green Axe', *COLORS.map { |color| "#{color} Bow" },
      *COLORS.map { |color| "#{color} Dagger" }, *COLORS.map { |color| "#{color} Tome" }, 'Colorless Staff',
      *COLORS.map { |color| "#{color} Breath" }, *COLORS.map { |color| "#{color} Beast" },
    ].freeze
    SEAL = /\ASSID_/

    def initialize(assets = Assets.new, maps = Maps.new(assets))
      @assets = assets
      @maps = maps
    end

    def data = { 'units' => units, 'skills' => skills }

    private

    def units
      ids = @maps.units
      enemies = @assets.records('Enemy').select { |enemy| ids.include?(enemy['id_tag']) }
      enemies.sort_by { |enemy| enemy['id_tag'] }.map do |enemy|
        id = enemy['id_tag']
        { 'id' => id, 'full_name' => message("M#{id}") || id,
          'move_type' => MOVES.fetch(enemy['move_type']), 'weapon_type' => WEAPONS.fetch(enemy['weapon_type']), }
      end
    end

    # the Sacred Seals which exist, and what the heroes learn with its refines, are in feh-data
    def skills
      (@maps.skills - learned).sort.filter_map do |id|
        record = records[id.sub(SEAL, 'SID_')]
        record && skill(id, record)
      end
    end

    def records = @records ||= @assets.skills.to_h { |skill| [skill['id_tag'], skill] }

    def learned
      own = @assets.records('Person').flat_map { |hero| hero['skills'].flatten.compact }.to_set
      effects = records.values.select { |skill| own.include?(skill['refine_base']) && !stats_refine?(skill) }
      seals = @assets.records('SkillAccessory').map { |seal| seal['id_tag'] }
                     .reject { |id| records.dig(id, 'enemy_only') }.map { |id| id.sub('SID_', 'SSID_') }
      own.merge(effects.map { |skill| skill['id_tag'] }).merge(seals)
    end

    # their path is one for each stat, the others are 1 and 2
    def stats_refine?(skill) = skill['refine_base'] && skill['refine_sort_id'] > 2

    def skill(id, record)
      seal = id.match?(SEAL)
      category = seal ? 'sacredseal' : Maps::SLOTS.fetch(record['category'])
      { 'id' => id, 'name' => message(record['name_id']) || id, 'category' => category,
        'might' => (record['might'] if category == 'weapon'),
        'range' => (record['range'] if record['range'].positive?),
        'cd' => (record['cooldown_count'] if category == 'special'),
        'stats' => (refined_stats(record) if stats_refine?(record)), }.compact
    end

    # its description may tell other stats, and its might has a part of the Atk
    def refined_stats(record)
      stats = record['refine_stats']
      might = record['might'] - records.fetch(record['refine_base'])['might']
      stats.merge('atk' => stats['atk'] - might).reject { |_, value| value.zero? }
    end

    def message(key) = @assets.messages[key]
  end
end
