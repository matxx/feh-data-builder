# frozen_string_literal: true

module FehSkillEffects
  module Description
    # The targets known by their whole text => their `who`
    module TargetNames
      ALL = {
        # the one who fights a foe of the group
        'combat target' => 'combat_target',
        'unit' => 'unit', 'foe' => 'foe', 'target' => 'target', 'target ally' => 'target_ally',
        'target foe' => 'foe', 'that ally' => 'that_ally', 'the ally' => 'that_ally', 'ally' => 'ally',
        'that foe' => 'foe', 'all allies' => 'allies', 'all foes' => 'foes', 'those allies' => 'those_allies',
        'those foes' => 'those_foes', 'those units' => 'those_units', 'them' => 'those_units', "unit's support partner" => 'support_partner',
        'ally that has been dealt the most damage' => 'most_damaged_ally', 'unit or ally' => 'unit_or_ally',
        'unit and target ally or unit and targeting ally' => 'unit_and_target', 'unit and target ally' => 'unit_and_target',
        'target ally or targeting ally' => 'target_ally', 'unit and those allies' => 'unit_and_those_allies',
        'unit and all allies' => 'unit_and_allies', 'nearest ally' => 'nearest_ally', 'closest foes' => 'nearest_foes', 'foes' => 'foes', 'allies' => 'allies', 'nearest foes' => 'nearest_foes',
      }.freeze

      MOVE = '(?:infantry|armored|cavalry|flying)'
      # `infantry, armored, and cavalry`
      MOVES = "#{MOVE}(?:(?:, | and |, and )#{MOVE})*".freeze

      module_function

      # a name, or a list of names
      def move_types(text)
        types = text&.downcase&.scan(/#{MOVE}/o)
        types&.one? ? types.first : types
      end
    end
  end
end
