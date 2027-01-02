# frozen_string_literal: true

module FehDataBuilder
  # The captain skills of Summoner Duels: a player gives one to the captain of its team. No hero learns them.
  # Their records have their own folder and layout, and their texts their own keys.
  class CaptainSkills
    CATEGORY = 'captain'
    PREFIX = 'CAPTAIN_'
    FOLDER = 'RealTimePvP/CaptainSkill'
    NAME = 'MID_REALTIME_PVP_SKILL_'
    DESCRIPTION = 'MID_REALTIME_PVP_SKILL_H_'
    # a file of an update, ex: `v1100b_winter`. The first skills come from `211201_embla`, without version.
    # Its version is only a guess: until 9.0, the first file of a book had the skills of its next versions too.
    VERSION = /\Av(?<major>\d{2})(?<minor>\d{2})[a-z]_/

    def initialize(assets = Assets.new, updates = Updates.new)
      @assets = assets
      @updates = updates
    end

    # those of `skills.json`
    def skills
      unknown = @updates.captain_skills.keys - named.map { |_, record| name(record) }
      Updates.unknown(unknown.join(', ')) if unknown.any?

      named.map do |file, record|
        { 'id' => id(record), 'name' => name(record), 'category' => CATEGORY, 'icon_id' => record['icon_id'],
          'tier' => 1, **release(name(record), file), }
      end
    end

    # those of `skills-descriptions.json`
    def descriptions
      named.map do |_, record|
        full = Skills::WikiText.call(text(record))
        { 'id' => id(record), 'full' => full, **Skills::WikiText.parts(full) }
      end
    end

    # those of `skill-effects.json`: `unit` is the captain
    def effects
      named.map do |_, record|
        parsed = Description.parse(Description::Captains.normalize(text(record)))
        { 'id' => id(record), 'description' => text(record), 'effects' => parsed,
          'simplified' => Description::Renderer.render(parsed),
          'check' => Description::Check.call(parsed, *record['effects']), }
      end
    end

    private

    # [[name of the file, record]], without the placeholder `無し`
    def named = @assets.captain_skills.select { |_, record| name(record) }

    def id(record) = "#{PREFIX}#{record['id_tag']}"
    def name(record) = @assets.messages["#{NAME}#{record['id_tag']}"]
    def text(record) = @assets.messages.fetch("#{DESCRIPTION}#{record['id_tag']}")

    # from the updates, else guessed from the file
    def release(name, file)
      update = @updates.captain_skills[name]
      return { 'release_date' => update['date'], 'version' => update['version'] } if update

      match = VERSION.match(file)
      return {} unless match

      version = "#{match[:major].to_i}.#{match[:minor].to_i}"
      { 'release_date' => @updates.date(version), 'version' => version }.compact
    end
  end
end
