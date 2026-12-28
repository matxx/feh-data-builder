# frozen_string_literal: true

module FehDataBuilder
  # Build `maps.json`, the maps a player can choose:
  # - `stages`: see `Stages`;
  # - `maps`, by id: `width`, `height`, `terrain` (`terrain[y][x]`, indexes of `SRPG/Terrain`), `starts` (the spaces
  #   of the player's team), `turns` (to win), `defend` (turns to survive) and `units`.
  #
  # A unit has `id` (`PID_...` of a hero, `EID_...` of an enemy), `at`, `stats` (HP/Atk/Spd/Def/Res, without those of
  # its skills), `skills` (one per slot of `SLOTS`, `null` when empty), `rarity`, `level`, and, if any:
  # - `ally`: it is in the player's team;
  # - `cooldown`: of its Special at the start, when it is not the usual one;
  # - `turn`: it comes at the start of this turn;
  # - `conditional`: it comes when other units are defeated, or several times.
  class Maps
    SLOTS = %w[weapon assist special passivea passiveb passivec passivex sacredseal].freeze
    STATS = %w[hp atk spd def res].freeze

    def initialize(assets = Assets.new)
      @assets = assets
    end

    def data
      { 'stages' => stages, 'maps' => maps.to_h { |id, map| [id, simplified(id, map)] } }
    end

    # the ids of the units and of the skills on the maps
    def units = placed.to_set { |unit| unit['id_tag'] }
    def skills = placed.flat_map { |unit| self.class.skills(unit).compact }.to_set

    # an older map has no slot for the attuned and echo skills
    def self.skills(unit)
      *others, seal = unit['skills']
      others << nil if others.size == SLOTS.size - 2
      [*others, seal && seal.sub(/\ASID_/, 'SSID_')]
    end

    private

    def stages = @stages ||= Stages.new(@assets, @assets.maps.keys).rows

    def maps
      @maps ||= @assets.maps.slice(*stages.flat_map { |stage| stage['maps'].map { |map| map['id'] } })
    end

    # the units of these modes only hold the place of the real ones
    def placed = maps.reject { |id, _| placeholders?(id) }.values.flat_map { |map| map['units'] }
    def placeholders?(id) = %w[aether_raids rival_domains].include?(Stages.group(id))

    def simplified(id, map)
      field = map['field']
      { 'width' => field['width'], 'height' => field['height'], 'terrain' => field['terrain'],
        'starts' => map['player_pos'].map { |at| at.values_at('x', 'y') },
        'turns' => map['turns_to_win'].nonzero?, 'defend' => map['turns_to_defend'].nonzero?,
        'units' => placeholders?(id) ? [] : map['units'].map { |unit| simplified_unit(unit) }, }.compact
    end

    def simplified_unit(unit)
      { 'id' => unit['id_tag'], 'at' => unit['pos'].values_at('x', 'y'), 'stats' => unit['stats'].values_at(*STATS),
        'skills' => self.class.skills(unit), 'rarity' => unit['rarity'], 'level' => unit['lv'],
        'ally' => (true unless unit['is_enemy']),
        'cooldown' => (unit['cooldown_count'] unless unit['cooldown_count'].negative?),
        **arrival(unit), }.compact
    end

    # `spawn_turns`: 1 when it comes at the start of turn 2
    def arrival(unit)
      count = unit['spawn_count']
      return {} unless count.positive?

      fixed = count == 1 && unit['spawn_check'].nil? && unit['spawn_turns'].positive? &&
              unit.values_at('spawn_target_remain', 'spawn_target_kills').all?(&:negative?)
      fixed ? { 'turn' => unit['spawn_turns'] + 1 } : { 'conditional' => true }
    end
  end
end
