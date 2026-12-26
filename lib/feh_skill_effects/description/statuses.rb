# frozen_string_literal: true

module FehSkillEffects
  module Description
    # The definitions of statuses which quote their own effect: it is read like the sentence of a skill.
    module Statuses
      STATS = Vocabulary::STATS
      WORDS = {
        /\AGrants (?<stats>#{STATS}\+\d+) during combat and the following effect(?: for 1 turn)?: "(?<effect>[^"]+?)\.?"/o =>
          'Grants \k<stats> to unit during combat. \k<effect>.',
        /\AGrants the following effect for 1 turn: "(?<effect>[^"]+?)\.?"/ => '\k<effect>.',
        # a phase is the combats which its team initiates
        /During unit's first combat in player phase or enemy phase,/ =>
          "If it is unit's first combat initiated by unit or first combat initiated by foe that turn,",
        /unit initiates combat and is adjacent to an ally with (?<status>[A-Z][A-Za-z ]+) \(excluding unit\)/ =>
          'unit initiates combat and unit is adjacent to an ally with the \k<status> effect',
      }.freeze
      CONDITIONS = [
        [/\Aunit is adjacent to an ally with the (?<status>[A-Z][A-Za-z ]+) effect\z/,
         ->(m) { { 'type' => 'near_ally', 'who' => 'unit', 'within' => 1, 'status' => m[:status] } },],
      ].freeze

      module_function

      def normalize(text)
        WORDS.reduce(text) { |result, (from, to)| result.gsub(from, to) }
      end
    end
  end
end
