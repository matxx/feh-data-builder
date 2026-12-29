# frozen_string_literal: true

module FehDataBuilder
  class Skills
    # The `version` and the `release_date` of the skills:
    # - those of the update which added it, when `Updates` lists it: a refine, a new weapon, or a skill of a remix
    #   (`release_date_verified` tells it);
    # - else, those of its first owner, whose release date can be missing or be a guess (see `Units::Guesses`).
    class Releases
      VERIFIED = { 'release_date_verified' => 'manually' }.freeze
      # weapons no hero has. The first two have the dates of the same weapon in another color.
      WITHOUT_OWNER = {
        /\AKeen (?:Blár|Rauðr)wolf/ => ['2.0', '2017-12-02'],
        /\A(?:Armorsmasher|Slaying Hammer)/ => ['2.9', '2018-09-14'],
        /\AAtlas\+/ => ['4.3', '2020-03-31'],
      }.freeze

      # records: all the skills, by id
      def initialize(records:, heroes:, updates:)
        @heroes = heroes
        @listed = Listed.new(records:, heroes:, updates:).releases
        @remixes = Remixes.new(records:, heroes:, updates:)
      end

      # => { 'release_date', 'version', 'release_date_verified' }
      def call(skill) = @listed[skill.id] || first_release(skill) || without_owner(skill)

      # the date of the remix which gave the skill to the hero, if any
      def addition_date(hero, id) = @remixes.of(hero).dig(id, 'date')

      private

      # the oldest one of its owners. Those of a refine are those of its weapon.
      def first_release(skill)
        first = owners[skill.base_id || skill.id]&.min_by { |release| sort_key(release) }
        return if first.nil?

        { 'release_date' => first['date'], 'version' => first['version'],
          **(first['remix'] && !skill.weapon? ? VERIFIED : {}), }
      end

      # (a remix comes with its version, the heroes come later)
      def sort_key(release)
        [release['version'].split('.').map(&:to_i), release['remix'] ? 0 : 1, release['date'] || '9999']
      end

      def without_owner(skill)
        version, date = WITHOUT_OWNER.find { |pattern, _| skill.name.match?(pattern) }&.last
        version ? { 'release_date' => date, 'version' => version } : {}
      end

      # { skill id => [{ 'date', 'version', 'remix' }] }
      def owners
        @owners ||= @heroes.each_with_object({}) do |hero, owners|
          own = { 'date' => hero.guesses['release_date'], 'version' => hero.version }
          remixed = @remixes.of(hero)
          hero.skills.each_key { |id| (owners[id] ||= []) << remixed.fetch(id, own) }
        end
      end
    end
  end
end
