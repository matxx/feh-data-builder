# frozen_string_literal: true

module FehDataBuilder
  # Build the files about the skills of the heroes, from the files of the game only:
  # - `skills.json`: `skills`;
  # - `skills-descriptions.json`: `descriptions`;
  # - `skills_units.json`: `owners`.
  #
  # They have the skills a hero knows, those a hero can inherit, their refines with an effect, the Sacred Seals (their
  # id starts with `SSID_`: a seal and a skill can be the same record), the Duo, Harmonized and Emblem skills, and the
  # captain skills (see `CaptainSkills`), which have no owner.
  #
  # `release_date` can be missing, or be a guess (see `Releases`). The `skills-extras.json` of feh-data overrides it.
  class Skills
    # the kinds of heroes who have their own skill, which has no name
    CUSTOM = %w[duo harmonized emblem].freeze

    def initialize(assets = Assets.new, updates = Updates.new, units: Units.new(assets, updates))
      @assets = assets
      @updates = updates
      @units = units
    end

    # sorted by name, the others by id
    def skills
      rows = (exported + seals).map { |skill| row(skill) } + custom_heroes.map { |hero| custom_row(hero) }
      rows += captain_skills.skills
      rows.sort_by { |row| [SortableName.call(row['name']), row['id']] }
    end

    def descriptions
      texts = Descriptions.new(records:, messages: @assets.messages)
      rows = (exported + seals).filter_map { |skill| texts.call(skill) }
      rows += captain_skills.descriptions + custom_descriptions(texts)
      rows.sort_by { |row| row['id'] }
    end

    # the rarities where each hero has its skills (`default`: equipped, 0 if never; `unlock`: available)
    def owners
      ids = exported.map(&:id)
      rows = @units.heroes.flat_map { |hero| known(hero, ids) }
      rows += custom_heroes.map do |hero|
        { 'unit_id' => hero.id, 'skill_id' => custom_id(hero), 'default' => 0, 'unlock' => 1 }
      end
      rows.sort_by { |row| row.values_at('unit_id', 'skill_id') }
    end

    private

    def known(hero, ids)
      hero.skills.slice(*ids).map do |id, rarities|
        { 'unit_id' => hero.id, 'skill_id' => id, **rarities,
          'addition_date' => releases.addition_date(hero, id), }.compact
      end
    end

    # all of them by id, those of the enemies included
    def records
      @records ||= @assets.skills.to_h { |record| [record['id_tag'], Skill.new(record, messages: @assets.messages)] }
    end

    # (a refine goes with its weapon)
    def exported
      @exported ||= records.values.select { |skill| skill.playable? && available.include?(skill.base_id || skill.id) }
    end

    # the ids of the skills a hero knows or can inherit
    def available
      @available ||= @units.heroes.flat_map { |hero| hero.skills.keys }.to_set
                           .merge(records.values.select(&:inheritable?).map(&:id))
    end

    # (the placeholder `SID_無し` has no name)
    def seals
      @seals ||= @assets.records('SkillAccessory').filter_map { |seal| records[seal['id_tag']] }
                        .select { |skill| skill.name && !skill.enemy_only? }.map(&:to_seal)
    end

    def captain_skills = @captain_skills ||= CaptainSkills.new(@assets, @updates)
    def custom_heroes = @units.heroes.select { |hero| CUSTOM.include?(hero.kind) }
    def custom_id(hero) = "#{hero.kind.upcase}_#{hero.id}"

    def custom_descriptions(texts)
      custom_heroes.map { |hero| texts.custom(custom_id(hero), hero.custom_skill) }
    end

    def custom_row(hero)
      { 'id' => custom_id(hero), 'name' => hero.full_name, 'category' => hero.kind, 'is_prf' => true, 'tier' => 1,
        'release_date' => hero.guesses['release_date'], 'version' => hero.version, }.compact
    end

    def row(skill)
      tree = skill.seal? ? seals_tree : skills_tree
      released = skill.seal? ? {} : releases.call(skill)
      links = { 'upgrade_ids' => tree.upgrades(skill.id), 'downgrade_ids' => tree.downgrades(skill.id) }
      { **skill.to_h, **refines_of(skill), 'tier' => tree.tier(skill.id), **released, **links }.compact
    end

    # those which only change the stats too: they are not exported
    def refines_of(skill)
      return {} if skill.seal? || !refines.key?(skill.id)

      { 'has_refine' => true, 'refines_max_sp' => refines[skill.id].map(&:sp).max }
    end

    def refines = @refines ||= records.values.select(&:base_id).group_by(&:base_id)
    def skills_tree = @skills_tree ||= Tree.new(exported)
    def seals_tree = @seals_tree ||= Tree.new(seals)
    def releases = @releases ||= Releases.new(records:, heroes: @units.heroes, updates: @updates)
  end
end
