# frozen_string_literal: true

module FehDataBuilder
  # The date, refines, remixes and new captain skills of each version, from `db/updates.json`: the files of the game
  # do not tell them.
  #   { version, date, refines: [{ unit, weapon, new }], remixes: [{ unit, skills }], inheritables: [{ skill, new }],
  #     captain_skills: [name] }
  class Updates
    FILE = File.expand_path('../../db/updates.json', __dir__)

    def initialize(rows = JSON.parse(File.read(FILE)))
      @rows = rows.sort_by { |row| row['version'].split('.').map(&:to_i) }
    end

    # the date of a version, nil when it is not listed
    def date(version) = @rows.find { |row| row['version'] == version }&.fetch('date')

    # the date of the first refine (or new weapon) of a hero, by full name (`Name: Title`, as in the game)
    def refine_dates = @refine_dates ||= first_dates('refines')

    # the date of the first remix of a hero, by full name
    def remix_dates = @remix_dates ||= first_dates('remixes')

    # [[update, [name of a skill]]]: the remixes of a hero, by full name
    def remixes_of(unit)
      @remixes ||= items('remixes').group_by { |_, item| item['unit'] }
      @remixes.fetch(unit, []).map { |update, item| [update, item['skills']] }
    end

    # [{ unit, skills }]
    def remixes = items('remixes').map(&:last)

    # [[update, { unit, weapon, new } or { skill, new }]]: the refined skills, and the new ones (`new`)
    def skills = items('refines') + items('inheritables')

    # { name of a captain skill => its update }
    def captain_skills = @captain_skills ||= items('captain_skills').to_h(&:reverse)

    # a misspelled name would be ignored, and its dates would be wrong
    def self.unknown(name) = raise(ArgumentError, "unknown name in the updates: #{name}")

    private

    def items(list) = @rows.flat_map { |row| row.fetch(list, []).map { |item| [row, item] } }

    def first_dates(list)
      @rows.each_with_object({}) do |row, dates|
        row.fetch(list, []).each { |item| dates[item['unit']] ||= row['date'] }
      end
    end
  end
end
