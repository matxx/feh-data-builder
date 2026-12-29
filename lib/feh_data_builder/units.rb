# frozen_string_literal: true

module FehDataBuilder
  # Build the files about the heroes, from the files of the game only:
  # - `units.json`: `units`;
  # - `units-arts.json`: `arts`;
  # - `units-stats.json`: `stats`;
  # - `units-stats-ranks.json`: `ranks`.
  #
  # The game does not tell everything: `gender`, `release_date`, `theme`, `is_special`, `is_brave`, `is_fallen` and the
  # `abbreviated_name` made from them are guessed (see `Guesses`), and can be missing. The `units-extras.json` of
  # feh-data, made from the wiki, overrides them once the wiki knows the hero.
  class Units
    # their id was another one in the wiki, and it is in the links and in the saved data of feh-peeler
    IDS = { 'PID_シャロン2味方' => 'PID_シャロン22025味方' }.freeze

    def initialize(assets = Assets.new, updates = Updates.new)
      @assets = assets
      @updates = updates
    end

    # sorted by name, the others by id
    def units = heroes.sort_by { |hero| [sortable(hero.full_name), hero.id] }.map { |hero| unit(hero) }
    def arts = by_id.map { |hero| { 'id' => hero.id, **hero.arts } }
    def stats = by_id.map { |hero| { 'id' => hero.id, **hero.stats.to_h } }

    def ranks
      columns = [*Stats::NAMES, 'bst'].to_h { |name| [name, ranks_of(name)] }
      by_id.map do |hero|
        { 'id' => hero.id, **columns.to_h { |name, rank| ["rank_#{name}", rank[hero.stats.level40[name]]] } }
      end
    end

    private

    def by_id = heroes.sort_by(&:id)

    # { value => rank }: the number of heroes with a better stat, plus one
    def ranks_of(name)
      values = heroes.map { |hero| hero.stats.level40.fetch(name) }
      values.uniq.to_h { |value| [value, values.count { |other| other > value } + 1] }
    end

    def heroes
      @heroes ||= begin
        guesses = Guesses.new(@assets.updates('Person'))
        skills = @assets.skills.to_h { |skill| [skill['id_tag'], skill] }
        # (not the placeholder `PID_無し`)
        @assets.records('Person').select { |person| person['id_num'].positive? }.map do |person|
          Hero.new(person, messages: @assets.messages, skills:, guesses:,
                           resplendent: resplendent.include?(person['id_tag']),)
        end
      end
    end

    def resplendent = @resplendent ||= @assets.costumes.to_set { |costume| costume['hero_id'] }

    # "Líf: Wings of Despair" is with the "L"
    def sortable(name)
      name.downcase.gsub(/[ðøþæ]/, 'ð' => 'd', 'ø' => 'o', 'þ' => 'th', 'æ' => 'ae')
          .unicode_normalize(:nfd).gsub(/\p{Mn}/, '')
    end

    def unit(hero)
      { 'id' => hero.id, **hero.names, 'abbreviated_name' => AbbreviatedName.call(hero), **hero.guesses,
        **hero.record, **hero.kinds, **dates(hero.game_name), 'version' => hero.version,
        'image_url_for_portrait' => hero.portrait, 'bst' => hero.stats.level40['bst'], **Scores.call(hero), }.compact
    end

    def dates(name)
      { 'refine_date' => @updates.refine_dates[name], 'remix_date' => @updates.remix_dates[name] }
    end
  end
end
