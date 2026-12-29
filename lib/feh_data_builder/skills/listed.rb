# frozen_string_literal: true

module FehDataBuilder
  class Skills
    # The releases of the refines, of the new weapons and of the new inheritable skills which `Updates` lists by name.
    class Listed
      # records: all the skills, by id
      def initialize(records:, heroes:, updates:)
        @records = records
        @heroes = heroes.to_h { |hero| [hero.game_name, hero] }
        @updates = updates
        @refines = records.values.select(&:base_id).group_by(&:base_id)
        @bases = records.values.reject(&:base_id).group_by(&:game_name)
      end

      # { skill id => { 'release_date', 'version', 'release_date_verified' } }
      def releases
        @updates.skills.each_with_object({}) do |(update, item), releases|
          release = { 'release_date' => update['date'], 'version' => update['version'], **Releases::VERIFIED }
          skills(item).flat_map { |skill| released(skill, item['new']) }.each { |skill| releases[skill.id] = release }
        end
      end

      private

      # a new skill comes with its refines
      def released(skill, new) = [*(skill if new), *@refines[skill.id]]

      # an inheritable skill can have several colors
      def skills(item)
        return @bases.fetch(item['skill']) { unknown(item['skill']) } if item['skill']

        hero = @heroes[item['unit']] || unknown(item['unit'])
        [weapon(hero, item['weapon']) || unknown(item['weapon'])]
      end

      # the one of the hero (there are several "Falchion"), else the only one with this name: some weapons are only
      # obtained by evolution
      def weapon(hero, name)
        own = hero.skills.keys.map { |id| @records.fetch(id) }
        own.find { |skill| skill.game_name == name } || @bases.fetch(name, []).find(&:weapon?)
      end

      def unknown(name) = raise(ArgumentError, "unknown name in the updates: #{name}")
    end
  end
end
