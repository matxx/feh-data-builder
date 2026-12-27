# frozen_string_literal: true

module FehSkillEffects
  module Description
    # What skills do on the map around a combat, an Assist or Canto: another action after the combat of an ally, the foes
    # near both units of an Assist, the extra movement which Stall takes back.
    module OnMap
      STATS = Vocabulary::STATS
      EXTRA_MOVE = '"unit can move 1 extra space"'
      FROM_BOTH = 'of both unit and target ally(?: or unit and targeting ally)? after movement'
      WORDS = {
        # 自分が行動済みで、味方が戦闘した時、味方の戦闘後
        /After unit acts, if (?<if>[^,]*?\bally\b[^,]*? (?:initiates|enters into) combat), grants another action to unit after ally's combat,/ =>
          "After ally's combat, if unit has already acted, and if \\k<if>, grants another action to unit,",
        /If (?<if>[^.,]*?\bally\b[^.,]*? combat\b[^.,]*?), grants another action to that ally after combat/ =>
          "After ally's combat, if \\k<if>, grants another action to that ally",
        # 移動後の自分と相手それぞれの周囲４マス以内にいる、最も近い敵
        /on (?:nearest|closest) foes within (?<n>\d) spaces #{FROM_BOTH}(?: through their next actions)? and on foes within (?<splash>\d) spaces of those foes(?<savior> equipped with a skill that can trigger the Savior effect)?/o =>
          'on nearest foes to unit and target ally within \k<n> spaces and foes within \k<splash> spaces of those foes\k<savior>',
        /to allies within (?<n>\d) spaces #{FROM_BOTH} \(including unit and that ally\), and then neutralizes remaining negative status effects/o =>
          'to unit, target ally, and allies within \k<n> spaces of unit and target ally, and neutralizes any 【Penalty】 on ' \
          'unit, target ally, and allies within \k<n> spaces of unit and target ally',
        /within two spaces of unit and target ally for one turn/ => 'within 2 spaces of unit and target ally for 1 turn',
        /to target ally, unit, and Pair Up cohort \(if any\)/ => 'to unit and target ally',
        # the bonuses of an Assist, in both directions
        /grants any ?【?Bonus】? ?active on unit to target ally, and any active on target ally to unit/i =>
          'grants any Bonus on unit to target ally, grants any Bonus on target ally to unit',
        /Grants any ?【Bonus】 ?active on target ally to unit and Pair Up cohort \(if any\)/ => 'Grants any Bonus on target ally to unit',
        # 自分と相手を含む味方に、その状態の者がいない時
        /there is no ally on the map with ?(?<status>【[^】]+】) ?\(including unit and target ally\)/ => 'there is no unit on the map with \k<status>',
        # one sentence for each unit
        /(?<![^\s.])Also, grants ?(?=【)/ => 'Grants ',
        /Grants another action to target ally and grants (?<stats>#{STATS}\+\d+) and (?<charge>Special cooldown charge \+\d) per attack during combat to that ally for 1 turn\./o =>
          'Grants another action to target ally. Grants \k<stats> and "Special cooldown charge +1 per attack during combat" to target ally for 1 turn.',
        /Also, if the target ally is a dragon, target can move 1 extra space\./ =>
          "If target ally is a dragon ally, grants #{EXTRA_MOVE} to target ally for 1 turn.",
        /(?<before>Grants #{STATS}\+\d+ and ?【Pathfinder】)\./o => ->(m) { "#{m[:before].sub(/ and ?【/, '. Enables 【')}." },
        /(?<=is used, )enables ?(?<canto>【Canto \([^)]+\)】) ?on unit and grants/ => 'grants \k<canto> to unit and grants',
        /On turn 2 onward, if (?<if>unit has used an Assist skill on the current turn), after Canto, / =>
          'After Canto, if it is turn 2 onward, and if \k<if>, ',
        # Stall takes back the movement of the skill
        /(?<= to unit) \(that turn only; does not stack\), and after start-of-turn skills trigger, (?=if ?【Stall】)/ =>
          ' (that turn only; does not stack). After start-of-turn skills trigger, ',
        /If ?【Stall】 ?is active on unit after start-of-turn skills trigger, neutralizes #{EXTRA_MOVE} on unit/o =>
          "After start-of-turn skills trigger, if 【Stall】 is active on unit, neutralizes the #{EXTRA_MOVE} effect of this skill",
        # 戦闘後、奥義発動時
        /If unit initiates combat, when unit's Special triggers, grants another action to unit after combat/ =>
          "After combat, if unit initiates combat, and if unit's Special triggered, grants another action to unit",
        /(?<=, )if there is only one (?<ally>ally with the highest HP among allies who have already acted) in spaces adjacent to unit after movement \(excluding target of Rally or movement Assist skill and allies with Sing or Dance\), grants another action to that ally/ =>
          'grants another action to the only \k<ally> next to unit',
        /(?<if>If a Rally or movement Assist skill is used by unit) and if (?<ally>target ally has already entered combat on the current turn) and completed their action, grants another action to that ally\. If Canto has already been triggered by target ally, re-enables Canto/ =>
          '\k<if>, if \k<ally>, and if target ally has already acted, grants another action to target ally, and if Canto has already been triggered by ' \
          'target ally, re-enables Canto',
        /Regarding ?(?<status>【[^】]+】) ?granted to player army, the effect will now trigger even if the following condition is met:\s*"if unit initiates combat and is within (?<n>\d) spaces of an ally with [^"]+"\.?/ =>
          'Extends 【Dual Strike】 of player army to \k<n> spaces.',
      }.freeze

      CONDITIONS = [
        [/\A(?:unit's )?support partner or (?:an )?ally within (?<n>\d) spaces of unit initiates combat\z/,
         ->(m) { { 'type' => 'ally_initiates', 'within' => m[:n].to_i, 'or_partner' => true } },],
        [/\Aan ally within (?<n>\d) spaces of unit initiates combat\z/, ->(m) { { 'type' => 'ally_initiates', 'within' => m[:n].to_i } }],
        [/\Aally initiates combat and is within (?<n>\d) spaces of unit\z/, ->(m) { { 'type' => 'ally_initiates', 'within' => m[:n].to_i } }],
        [/\Aally initiated combat and ?【(?<status>[^】]+)】 ?is active on that ally\z/, ->(m) { { 'type' => 'ally_initiates', 'status' => m[:status] } }],
        [/\Aan ally within (?<n>\d) spaces of unit enters into combat\z/, ->(m) { { 'type' => 'ally_fights', 'within' => m[:n].to_i } }],
        [/\Atarget ally has already entered combat on the current turn\z/,
         ->(_) { { 'type' => 'entered_combat_this_turn', 'who' => 'target_ally' } },],
        [/\Atarget ally has already acted\z/, ->(_) { { 'type' => 'acted', 'who' => 'target_ally' } }],
        [/\Aally has entered combat during the current turn\z/,
         ->(_) { { 'type' => 'ally_on_map', 'entered_combat' => true } },],
        [/\Aallies with the ?【(?<status>[^】]+)】 ?effect active are on the map\z/, ->(m) { { 'type' => 'ally_on_map', 'status' => m[:status] } }],
        [/\Athere is no unit on the map with ?【(?<status>[^】]+)】\z/,
         ->(m) { { 'type' => 'ally_on_map', 'status' => m[:status], 'include' => 'unit', 'negated' => true } },],
        [/\Aunit used Special skill on the current turn\z/, ->(_) { { 'type' => 'special_triggered_this_turn', 'who' => 'unit' } }],
        [/\Atarget ally is a (?<kind>dragon|beast) ally\z/, ->(m) { { 'type' => 'weapon', 'who' => 'target_ally', 'weapons' => [m[:kind]] } }],
      ].freeze

      KINDS = '(?:dragon|beast|sword|lance|axe|bow|dagger|magic|staff|infantry|armored|cavalry|flying)'
      TARGETS = [
        [/\Anearest foes to unit and target ally within (?<n>\d) spaces and foes within (?<splash>\d) spaces of those foes(?<savior> equipped with a skill that can trigger the Savior effect)?\z/,
         lambda { |m|
           { 'who' => 'nearest_foes', 'within' => m[:n].to_i, 'of' => 'unit_and_target', 'splash' => m[:splash].to_i,
             'splash_savior_skill' => m[:savior] && true, }.compact
         },],
        [/\Aunit, target ally, and allies within (?<n>\d) spaces of unit and target ally\z/,
         ->(m) { { 'who' => 'allies', 'include' => 'unit_and_target', 'within' => m[:n].to_i, 'of' => 'unit_and_target' } },],
        # weapons and movement types together
        [/\A(?:(?<include>unit) and )?(?<kinds>#{KINDS}(?:, (?:and )?#{KINDS})+) allies within (?<n>\d) spaces of unit\z/o,
         lambda { |m|
           { 'who' => 'allies', 'include' => m[:include], 'within' => m[:n].to_i, 'classes' => m[:kinds].scan(/#{KINDS}/o) }.compact
         },],
        [/\Athe only ally with the highest HP among allies who have already acted next to unit\z/,
         lambda { |_|
           { 'who' => 'ally', 'highest' => ['hp'], 'only_one' => true, 'within' => 1, 'acted' => true, 'exclude' => %w[target refreshers] }
         },],
      ].freeze

      EFFECTS = [
        [/\Agrants any Bonus on (?<from>unit|target ally) to (?<to>unit|target ally)\z/i,
         lambda { |m|
           { 'type' => 'copy_bonuses', 'from' => m[:from] == 'unit' ? 'unit' : { 'who' => 'target_ally' }, 'with_stats' => true,
             'target' => { 'who' => m[:to].tr(' ', '_') }, }
         },],
        [/\AExtends ?【(?<status>[^】]+)】 ?of player army to (?<n>\d) spaces\z/,
         ->(m) { { 'type' => 'extended_status', 'status' => m[:status], 'within' => m[:n].to_i } },],
      ].freeze

      module_function

      def normalize(text)
        WORDS.reduce(text) do |result, (from, to)|
          to.is_a?(Proc) ? result.gsub(from) { to.call(::Regexp.last_match) } : result.gsub(from, to)
        end
      end
    end
  end
end
