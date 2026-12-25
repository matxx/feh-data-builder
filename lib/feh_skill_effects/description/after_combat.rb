# frozen_string_literal: true

module FehSkillEffects
  module Description
    # The movements after combat: Hit and Run, Drag Back, Knock Back, Lunge.
    module AfterCombat
      # the two sentences of Drag Back are one movement, and Lunge comes after the damage of its sentence
      WORDS = {
        /(?<=unit moves 1 space away) after combat\. Target foe moves to unit's previous space(?=\.)/ =>
          " and foe moves to unit's previous space after combat",
        / and then unit and target foe swap spaces/ => ', and unit and target foe swap spaces',
      }.freeze
      EFFECTS = {
        'unit moves 1 space away' => { 'type' => 'move_away', 'who' => 'unit', 'value' => 1 },
        'target foe moves 1 space away' => { 'type' => 'move_away', 'who' => 'foe', 'value' => 1 },
        'foe is moved 1 space away' => { 'type' => 'move_away', 'who' => 'foe', 'value' => 1 },
        "foe moves to unit's previous space" => { 'type' => 'follow', 'who' => 'foe' },
        'unit and target foe swap spaces' => { 'type' => 'swap_spaces', 'with' => 'foe' },
        'unit and support partner swap spaces' => { 'type' => 'swap_spaces', 'with' => 'support_partner' },
      }.freeze
      # the words that start one of these effects in a list
      START = /unit and (?:target foe|support partner) swap\b|target foe moves\b|foe is moved\b/i

      module_function

      def normalize(text)
        WORDS.reduce(text) { |result, (from, to)| result.gsub(from, to) }
      end
    end
  end
end
