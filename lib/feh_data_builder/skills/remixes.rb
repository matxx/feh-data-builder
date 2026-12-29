# frozen_string_literal: true

module FehDataBuilder
  class Skills
    # The skills that the remixes gave to the heroes.
    class Remixes
      # lower tiers of a remixed skill which the hero had since its release
      BEFORE_REMIX = {
        'Ashera: Order Goddess' => ['Lull Spd/Res 1', 'Lull Spd/Res 2', 'Lull Spd/Res 3'],
        'Askr: God of Openness' => ['Atk/Def Bulwark 1', 'Atk/Def Bulwark 2', 'Atk/Def Bulwark 3'],
        'Eirika: Graceful Resolve' => ['Atk/Spd Solo 1', 'Atk/Spd Solo 2', 'Atk/Spd Solo 3'],
        'Embla: God of Closure' => ['Beast Agility 1', 'Beast Agility 2', 'Beast Agility 3'],
        'Fae: Childlike Dragon' => ["Dragon's Ire 1", "Dragon's Ire 2", "Dragon's Ire 3"],
        'Fjorm: Princess of Ice' => ['Atk/Def Bond 1', 'Atk/Def Bond 2', 'Atk/Def Bond 3'],
        'Hel: Death Sovereign' => ['Distant Counter'],
        'Lilina: Firelight Leader' => ['Sabotage Res 1', 'Sabotage Res 2', 'Sabotage Res 3'],
        'Lucina: Glorious Archer' => ['Death Blow 1', 'Swift Sparrow 1', 'Swift Sparrow 2'],
        'Marth: Hero-King' => ['Draconic Aura', 'Dragon Gaze'],
        'Medeus: Earth-Dragon King' => ['Canto Control 1', 'Canto Control 2', 'Canto Control 3'],
        "Nótt: Moon's Elegance" => ['Distant Counter'],
        'Plumeria: Lewd Dream' => ['Atk/Res Rein 1', 'Atk/Res Rein 2', 'Atk/Res Rein 3'],
        'Reginn: Bearing Hope' => ['Panic Smoke 1', 'Panic Smoke 2', 'Panic Smoke 3'],
        'Seiðr: Goddess of Hope' => ['Chill Res 1'],
        'Seliph: Scion of Light' => ['Distant Counter'],
        'Shez: Sharpest Blades' => ['Seal Spd 1'],
        'Veronica: Princess Rising' => ['S/R Far Trace 1', 'S/R Far Trace 2', 'S/R Far Trace 3'],
        'Yune: Chaos Goddess' => ['Atk/Res Bond 1', 'Atk/Res Bond 2', 'Atk/Res Bond 3'],
        'Yuri: Underground Lord' => ['Sorcery Blade 1', 'Sorcery Blade 2', 'Sorcery Blade 3'],
      }.freeze

      # records: all the skills, by id
      def initialize(records:, heroes:, updates:)
        @records = records
        @updates = updates
        @remixes = {}
        check(heroes.to_h { |hero| [hero.game_name, hero] })
      end

      # { skill id => { 'date', 'version', 'remix' } }, of its first remix
      def of(hero)
        @remixes[hero.id] ||= begin
          listed = @updates.remixes_of(hero.game_name).flat_map { |update, names| listed_skills(hero, update, names) }
          lowers = listed.flat_map { |id, release| lower_tiers(hero, id).map { |lower| [lower, release] } }
          # (`to_h` keeps the last one)
          (listed + lowers).reverse.to_h
        end
      end

      private

      # every name must be the one of a hero, or of one of its skills
      def check(heroes)
        @updates.remixes.each do |remix|
          hero = heroes[remix['unit']] || Updates.unknown(remix['unit'])
          missing = remix['skills'] - remixable(hero).map(&:game_name)
          Updates.unknown("#{missing.join(', ')} (#{remix['unit']})") if missing.any?
        end
      end

      # (the new weapons are in the refines)
      def remixable(hero) = hero.skills.keys.map { |id| @records.fetch(id) }.reject(&:weapon?)

      def listed_skills(hero, update, names)
        release = { **update.slice('date', 'version'), 'remix' => true }
        remixable(hero).select { |skill| names.include?(skill.game_name) }.map { |skill| [skill.id, release] }
      end

      # they came with the remix, except the exclusive ones
      def lower_tiers(hero, id)
        lowers = @records.fetch(id).prerequisites.select { |lower| inherited?(hero, lower) }
        lowers.reject { |lower| before_remix?(hero, lower) } + lowers.flat_map { |lower| lower_tiers(hero, lower) }
      end

      def inherited?(hero, id) = hero.skills.key?(id) && !@records.fetch(id).exclusive?

      def before_remix?(hero, id)
        BEFORE_REMIX.fetch(hero.full_name, []).include?(@records.fetch(id).game_name)
      end
    end
  end
end
