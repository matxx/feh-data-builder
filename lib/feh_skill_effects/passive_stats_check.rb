# frozen_string_literal: true

module FehSkillEffects
  # Compare the passive stats read in each description (`permanent_stats` items and `stats` effects) with the
  # `stats` of the skill record.
  #
  # Stat refines (`_ATK`, `_SPD`... ids) are skipped: their stats are not written in the text. On other refines
  # HP is not compared, the refine's HP being outside the text; the stats may also include `refine_stats`.
  class PassiveStatsCheck
    STATS = %w[hp atk spd def res].freeze
    STAT_REFINE = /_(?:AGI|ATK|DEF|RES)\z/

    attr_reader :checked, :mismatches

    def initialize(entries, records)
      @checked = 0
      @mismatches = []
      entries.each do |entry|
        record = records[entry['id']]
        next if record.nil? || entry['id'].match?(STAT_REFINE)

        @checked += 1
        read = read_stats(entry['effects']['body'])
        @mismatches << [entry['id'], read, expected(record)] unless match?(read, record)
      end
    end

    private

    def match?(read, record)
      candidates = [expected(record), expected(record, refine: true)]
      if record['refine_base']
        read = read.merge('hp' => 0)
        candidates = candidates.map { |stats| stats.merge('hp' => 0) }
      end
      candidates.include?(read)
    end

    def expected(record, refine: false)
      STATS.to_h do |stat|
        [stat, record.dig('stats', stat).to_i + (refine ? record.dig('refine_stats', stat).to_i : 0)]
      end
    end

    def read_stats(body)
      sum = STATS.to_h { |stat| [stat, 0] }
      each_node(body) do |node|
        passive_stats(node).each do |stats, value|
          stats.each { |stat| sum[stat] += value } if value.is_a?(Integer)
        end
      end
      sum
    end

    # => [[stats, value], ...]
    def passive_stats(node)
      items = Array(node['items']).select { |item| item['type'] == 'permanent_stats' }
      items = [node] if node['type'] == 'stats'
      items.map { |item| [item['stats'], item['value']] }
    end

    def each_node(node, &)
      case node
      when Array then node.each { |child| each_node(child, &) }
      when Hash
        yield node
        node.each_value { |child| each_node(child, &) }
      end
    end
  end
end
