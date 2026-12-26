# frozen_string_literal: true

module FehSkillEffects
  module Description
    # Styles: another way to act, which the player chooses.
    #
    #   If unit transforms, unit can use the following【Style】:
    #   ――――― Thorns of Ruin Style ―――――
    #   Unit can attack foes 3 spaces away (unit cannot attack adjacent foes). ...
    #   ――――――――――
    #   => { 'style' => 'Thorns of Ruin Style', 'kind' => 'Style', 'if' => <condition>, 'body' => [sentence, ...] }
    #
    # `kind` is the keyword of the glossary, which holds the rules common to the【Range+ Style】ones. The sentences
    # about how a Style is used are rules (`style_once_per_turn`); the others are effects, active while it is used.
    module Styles
      INTRO = /(?:\A|(?<=[.)] ))(?:if (?<if>[^.]+?), (?:then )?)?unit can use the following ?(?:【(?<kind>[^】]+)】|(?<plain>Style))(?: when (?<when>[^.:]+))?:\z/i

      ALONE = /Damage dealt by unit's attacks and damage from foe's attacks during that combat are reduced to 0, and foes' Savior effects will not trigger/
      ONE_ALLY = 'the one ally with the highest HP among allies within 1 spaces of unit who have already acted'
      WORDS = {
        /Unit cannot move or attack structures, after-combat movement effects do not occur, (?<aoe>unit's area-of-effect Specials cannot be triggered, )?and remaining movement granted from Canto is treated as 0/ =>
          lambda { |m|
            ['Unit cannot move or attack structures', 'After-combat movement effects do not occur',
             m[:aoe] && "Unit's area-of-effect Specials cannot be triggered",
             'Remaining movement granted from Canto is treated as 0',].compact.join('. ')
          },
        'Unit cannot move and remaining movement granted from Canto is treated as 0' =>
          'Unit cannot move. Remaining movement granted from Canto is treated as 0',
        /This Style can be used only when unit's Range = (?<n>\d), cannot be used on the first turn, and once used, cannot be used for two turns/ =>
          'This Style can only be used if unit has Range = \k<n>. This Style cannot be used on the first turn. ' \
          'Once used, this Style cannot be used for two turns',
        /(?<=Range is treated as \d), including by skill effects determined by attack Range, like Pavise and Aegis/ => '',
        /\(#{ALONE} (?<note>\(Røkkr[^)]+\))\.\)/ =>
          "Damage from attacks is reduced to 0. Foes' Savior effects will not trigger \\k<note>.",
        ALONE => "Damage from attacks is reduced to 0. Foes' Savior effects will not trigger",
        /Grants weapon-triangle advantage against and inflicts weapon-triangle disadvantage on (?=[a-z ]+foes)/ =>
          'Unit has weapon-triangle advantage against ',
        /Grants one stage of weapon-triangle advantage against (?<foes>[a-z]+ foes) and inflicts one stage of weapon-triangle disadvantage on \k<foes>/ =>
          'Unit gains one stage of weapon-triangle advantage against \k<foes>',
        /Unit attacks twice and calculates damage at (?<n>\d+)%/ =>
          "Unit attacks twice and calculates damage from unit's attacks at \\k<n>%",
        /Unit deals \+(?<n>\d+) damage and neutralizes (?<what>foe's "reduces damage by X%" effects from non-Special skills) when unit's Special triggers during combat/ =>
          'When Special triggers, boosts damage by \k<n> and neutralizes \k<what>',
        /, neutralizes ?【Deep Wounds】 ?, and restores (?<n>\d+) HP to unit when unit deals damage to foe during combat/ =>
          ' and neutralizes Deep Wounds on unit during combat. When unit deals damage to foe during combat, restores \k<n> HP to unit',
        /(?:^|(?<=\. ))(?<first>Inflicts\b[^.]+? through (?:its|their) next action(?: \([^)]+\))?) and grants another action to unit after combat(?=\.|\z)/ =>
          ->(m) { "After combat, #{m[:first].sub('Inflicts', 'inflicts')} and grants another action to unit" },
        /If Assist skill is used and there is only one ally with the highest HP among allies who have already acted in spaces adjacent to unit \(excluding target of Assist skill and allies with Sing or Dance\), grants another action to that ally, and if Canto has already been triggered, re-enables Canto/ =>
          "If an Assist skill is used, grants another action to #{ONE_ALLY} besides target of Assist skill and allies with Sing or Dance. " \
          "If an Assist skill is used, re-enables Canto for #{ONE_ALLY} besides target of Assist skill and allies with Sing or Dance",
      }.freeze

      RULES = {
        'After an action where this Style is used, remaining activations of effect A are reduced by 1' => %w[style_uses_effect],
        'Change Style using the Style button at the bottom of the screen' => %w[style_button],
        "This arcane weapon's Style is disabled when unit is deployed using Pair Up or when unit is equipped with " \
        'skills (excluding status effects) that have a Style' => %w[style_disabled_by_others],
        'Unit cannot move' => %w[style_no_move],
        'Unit cannot move or attack structures' => %w[style_no_move style_no_structures],
        'Remaining movement granted from Canto is treated as 0' => %w[style_no_canto_remaining],
        'This Style cannot be used on the first turn' => %w[style_not_on_turn_1],
        'This Style is disabled when unit has another Style' => %w[style_disabled_by_others],
        'This Style is disabled when unit has another 【Style】' => %w[style_disabled_by_others],
        'After combat where this Style is used, removes this status' => %w[style_ends_status],
        'After combat where this 【Style】 is used, removes this status' => %w[style_ends_status],
        'When this Style grants another action to an ally, it cannot be used for two turns' =>
          %w[style_cooldown_2_turns_if_action],
      }.freeze

      RANGE = "(?:unit's Range prior to using this Style|\\d)"
      # the foe with the Range of the attack counterattacks too, as usual
      COUNTER = /\AUnit suffers a counterattack if any of the following conditions are met: foe is armored(?: with Range = (?<range>#{RANGE}))?,? (?:or )?foe can counterattack regardless of unit's range(?<distance>,? (?:or )?foe's Range is the same as the distance between unit and (?:the )?foe)?\z/
      BULWARK = /\ACannot move through spaces within (?<n>\d+|X) spaces of foe that has triggered the ?【?Bulwark】? ?effect \(does not apply if unit has a Pass skill(?:; X = unit's Range when using this Style)?\)\z/
      COLOR = /\AWhen determining weapon triangle, counts unit as (?<color>[a-z]+)(?: \(does not affect skill effects .+\))?\z/
      ARCANE = /\AUnit can attack foes X spaces away \(when unit is equipped with an Arcane weapon skill, X = (?<arcane>\d); otherwise X = (?<n>\d); unit cannot attack adjacent foes\)\z/
      MOVES = 'infantry|armored|cavalry|flying'
      SENTENCES = [
        [COUNTER, lambda { |m|
          range = { nil => 'any' }.fetch(m[:range]) { m[:range].match?(/\d/) ? m[:range].to_i : 'unit' }
          { 'type' => 'style_counter', 'armored' => range, 'same_distance' => m[:distance] && true }.compact
        },],
        [BULWARK, ->(m) { { 'type' => 'style_bulwark', 'within' => m[:n] == 'X' ? 'range' : m[:n].to_i } }],
        [COLOR, ->(m) { { 'type' => 'counts_as_color', 'color' => m[:color] } }],
        [ARCANE, ->(m) { { 'type' => 'attack_range', 'range' => m[:n].to_i, 'arcane_range' => m[:arcane].to_i } }],
        [/\AThis Style can only be used if unit has Range = (?<n>\d)\z/, ->(m) { { 'type' => 'style_range', 'range' => m[:n].to_i } }],
        [/\AUnit can use Assist skills on allies within (?<n>\d+) spaces of unit and within (?<rows>\d+) rows or \d+ columns centered on unit regardless of distance\z/,
         ->(m) { { 'type' => 'assist_area', 'within' => m[:n].to_i, 'rows' => m[:rows].to_i } },],
        [/\ADamage from attacks is reduced to 0\z/, ->(_) { { 'type' => 'no_damage' } }],
        [/\AUnit's area-of-effect Specials cannot be triggered\z/, ->(_) { { 'type' => 'prevent_area_special' } }],
      ].freeze

      TARGETS = [
        [/\A#{ONE_ALLY} besides target of Assist skill and allies with Sing or Dance\z/o, lambda { |_|
          { 'who' => 'ally', 'highest' => ['hp'], 'only_one' => true, 'within' => 1, 'acted' => true,
            'exclude' => %w[target refreshers], }
        },],
      ].freeze
      CONDITIONS = [
        [/\Aunit is equipped with their character-specific weapon skill\z/, ->(_) { { 'type' => 'own_weapon', 'who' => 'unit' } }],
        [/\Athere are no other allies on the player's team with the same ?【Style】\z/, ->(_) { { 'type' => 'style_unique' } }],
      ].freeze
      EFFECTS = [
        [/\AUnit has weapon-triangle advantage against (?<moves>(?:#{MOVES})(?: and (?:#{MOVES}))*) foes\z/o,
         ->(m) { { 'type' => 'triangle_advantage', 'moves' => m[:moves].split(' and ') } },],
        [/\AUnit gains one stage of weapon-triangle advantage against (?<moves>#{MOVES}) foes\z/o,
         ->(m) { { 'type' => 'triangle_stage', 'moves' => [m[:moves]] } },],
        [/\ADamage to foe from unit's first attack is reduced to a maximum of 1\z/,
         ->(_) { { 'type' => 'damage_cap', 'value' => 1, 'on' => 'first', 'who' => 'foe' } },],
        [/\Aneutralizes Deep Wounds on unit\z/i, ->(_) { { 'type' => 'neutralize', 'what' => 'deep_wounds', 'who' => 'unit' } }],
        [/\Are-enables use of that weapon skill's Style if it has already been used\z/i, ->(_) { { 'type' => 'reset_style' } }],
      ].freeze

      module_function

      def normalize(text)
        WORDS.reduce(text) do |result, (from, to)|
          to.is_a?(Proc) ? result.gsub(from) { to.call(::Regexp.last_match) } : result.gsub(from, to)
        end
      end

      # The words which introduce a Style => its node without its body, and the text before them
      def intro(text)
        match = INTRO.match(text)
        return [text, {}] unless match

        condition = match[:if] || match[:when]
        node = { 'kind' => match[:kind] || match[:plain], 'if' => condition && Conditions.parse(condition) }.compact
        [match.pre_match.strip, node]
      end

      # => a node, or nil
      def sentence(body)
        return { 'rule' => RULES[body].first, 'rules' => RULES[body] } if RULES.key?(body)

        SENTENCES.each do |pattern, builder|
          match = pattern.match(body)
          return { 'effects' => [builder.call(match)] } if match
        end
        nil
      end
    end
  end
end
