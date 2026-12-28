# frozen_string_literal: true

module FehDataBuilder
  # Where each map is in the menus of the game, in their order. One row per map, whatever its difficulties:
  # - `group`: one of `GROUPS`;
  # - `book`, `chapter`: of the story, of the paralogues and of the xenologues;
  # - `name`: in English;
  # - `feature`: of the terrains of Aether Raids;
  # - `maps`: `id` and `difficulty` (`Normal`...), from the easiest one.
  class Stages
    GROUPS = {
      /\AS[AB]?\d/ => 'story', /\AX\d/ => 'paralogues', /\AXX\d/ => 'xenologues',
      /\APA/ => 'basics', /\APB/ => 'skill_studies', /\APC/ => 'grandmaster',
      /\AL\d/ => 'legendary', /\AT\d/ => 'bound', /\A[UV]\d/ => 'events',
      # those which start by K1 are only for the Aether Resort
      /\AK0/ => 'aether_raids', /\AQ\d/ => 'rival_domains',
    }.freeze
    CHAPTERS = %w[story paralogues xenologues].freeze

    # `ids`: the maps which exist
    def initialize(assets, ids)
      @messages = assets.menu_messages.merge(assets.messages)
      @chapters = assets.records('StageScenario')
      events = assets.records('StageEvent').flat_map { |event| event['scenarios'] }
      @scenarios = (events + @chapters.flat_map { |chapter| scenarios_of(chapter) })
                   .to_h { |scenario| [scenario['id_tag'], scenario] }
      @ids = ids
    end

    def self.group(id) = GROUPS.find { |pattern, _| pattern.match?(id) }&.last

    def rows
      others = @ids.group_by { |id| self.class.group(id) }.except(nil, *CHAPTERS)
      chapters + GROUPS.values.uniq.flat_map { |group| others.fetch(group, []).then { |ids| grouped(group, ids) } }
    end

    private

    def scenarios_of(chapter) = chapter['maps'].flat_map { |map| map['scenarios'] }

    def chapters
      sorted = @chapters.sort_by { |chapter| [chapter['is_paralogue'], chapter['book'], chapter['sort_id']] }
      sorted.flat_map do |chapter|
        ids = scenarios_of(chapter).map { |scenario| scenario['id_tag'] } & @ids
        next [] if ids.empty?

        grouped(self.class.group(ids.first), ids, { 'book' => chapter['book'], 'chapter' => chapter_name(chapter) })
      end
    end

    def grouped(group, ids, place = {})
      ids.group_by { |id| stage_id(id) }.map do |stage, maps|
        { 'group' => group, **place, 'name' => name(group, stage), 'feature' => message("MID_SCF_#{stage}_Ex"),
          'maps' => maps.sort.map { |id| { 'id' => id, 'difficulty' => difficulty(id) }.compact }, }.compact
      end
    end

    # without the letter of the difficulty
    def stage_id(id) = id.sub(/(?<=\d)[A-Z]\z/, '')

    def chapter_name(chapter)
      id = chapter['id_tag']
      title = message("MID_CHAPTER_TITLE_#{id}")&.sub(/\ABook \w+, /, '')
      # the preface has no name of its own
      title ||= message("MID_STAGE_TITLE_#{stage_id(scenarios_of(chapter).first['id_tag'])}")&.sub(/: Part \d+\z/, '')
      joined(title, message("MID_CHAPTER_#{id}")) || id
    end

    def name(group, stage)
      title = message("MID_STAGE_TITLE_#{stage}")
      name = message("MID_STAGE_#{stage}")
      case group
      when *CHAPTERS then joined(part(title), name)
      when 'aether_raids' then message("MID_SCF_#{stage}")
      when 'rival_domains' then "Rival Domains #{stage[/\d+/].to_i}"
      when 'legendary', 'bound', 'events' then joined(name, message("MID_STAGE_HONOR_#{stage}"))
      else joined(title, name)
      end || stage
    end

    # "Chapter 1: Part 2", "Chapter 13-4", "Paralogue 1-2" => "Part 2"
    def part(title)
      number = title && title[/(?:Part |-)(\d+)\z/, 1]
      number ? "Part #{number}" : title
    end

    def difficulty(id)
      number = @scenarios[id]&.fetch('difficulty')
      # its scenarios are not in the files, and always have the same difficulties
      number ||= id[-1].ord - 'A'.ord if self.class.group(id) == 'rival_domains'
      number && message("MID_STAGE_TITLE_DIFFICULTY#{number}")
    end

    def joined(*parts)
      parts = parts.compact
      parts.join(': ') unless parts.empty?
    end

    def message(key) = @messages[key]&.tr("\n", ' ')
  end
end
