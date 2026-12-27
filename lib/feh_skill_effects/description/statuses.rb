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
        # the duration of the status, told again
        /(?<=\A|\. )For 1 turn, (?:if |(?=during unit's first))/ => 'If ',
        /If during unit's first combat in player phase and enemy phase,/ =>
          "If it is unit's first combat initiated by unit or first combat initiated by foe that turn,",
        / through unit's next action(?=\.)/ => ' through its next action',
        /for 1 turn(?=\.\z)(?<=trigger certain skill effects to unit for 1 turn)/ => '',
        # 時の陥穽: 戦闘中、攻撃、速さ、守備、魔防－４, on the unit which has the status
        /(?<=\AInflicts )(?<stats>#{STATS}-\d+) during combat\. (?=Neutralizes unit's skills)/o => '\k<stats> on unit during combat. ',
        /\(X = 1 if (?<if>unit can trigger .+?) \(Special trigger is accelerated\); otherwise, X = 2\)/ =>
          '(If \k<if>, X = 1; otherwise, X = 2.)',
        /(?<=Special cooldown count is reduced) \(Special trigger is accelerated\)/ => '',
        /(?<=and )2 or more allies \(excluding unit\) with (?<status>[A-Z][A-Za-z ]+?) are within (?<n>\d) spaces of unit/ =>
          'if 2 or more allies with \k<status> are within \k<n> spaces of unit',
        # 歌う、踊る: not when another effect gave the action, then removed from the whole team
        /\AAfter unit acts \(if Canto triggers, after Canto; .+?\), grants another action to unit, and if Canto .+?has been triggered\)\.\s*After the above effect .+?cohorts\)\./m =>
          'After unit acts (if Canto triggers, after Canto), if unit has already acted, grants another action to unit, ' \
          're-enables Canto, and neutralizes 【Perform】 on unit and allies on the map.',
        /3 × the total of the number of ?【?Bonus】? ?and ?【?Penalty】? ?effects active on unit, excluding stat bonuses and stat penalties/ =>
          'number of Bonus effects and Penalty effects active on unit, excluding stat bonuses and stat penalties, × 3',
        # 予知の罠
        /\AIf foe initiates combat and there were no combat instances on the current turn yet .+?Cancels Foresight Snare granted to your army\./m =>
          "If foe attacks unit before any combat of the phase, cancels foe's attack, inflicts 【Isolation】 and status " \
          'preventing counterattacks on foe through its next action, and neutralizes 【Foresight Snare】 on unit and allies on the map.',
        # 戦闘外ダメージ無効
        /\ANeutralizes damage outside of combat \(from skills .+?area-of-effect Specials\)?\./ => 'Neutralizes damage outside of combat.',
        # one limit, for the reduction only
        /\A(?<stats>Grants #{STATS}\+\d+ to unit) and reduces (?<reduces>damage from foe's first attack to a maximum of 1 during combat) \((?<first>"first attack" .+?second strikes); damage reduction effect only .+?for the entire map; .+?\)/o =>
          '\k<stats> during combat. Reduces \k<reduces> (\k<first>; once per turn on player phase and enemy phase for the entire map)',
        /Grants (?<stats>#{STATS})\+(?<amount>X × \d) to unit(?=,)/o => "Grants bonus to unit's \\k<stats> = \\k<amount>",
        # one effect, whose neutralization the first wordings tell without a verb
        /(?<=, and neutralizes any )【?Bonus】? ?active on target/ => '【Bonus】 active on target',
        /When ?【Canto Control】 ?is applied to unit, if unit's Range = 1, unit can move 2 spaces .+?instead of 0 spaces\./ =>
          'Canto Control lets unit move 2 spaces with Range = 1 and 1 space with Range = 2.',
        /When a foe triggers both "grants the.+?applied at the same time\)\./m => 'Prevents foes from stealing Bonus effects from unit.',
        /\((?<rule>This status cannot be granted to Heroes with Sing or Dance)\.\)/ => '\k<rule>.',
        /(?<=unit gets 2× SP after combat or after using an Assist skill) \(only highest value applied; does not stack\)/ => '',
        # 弱化を行動終了時に解除しない。この状態が解除される時、弱化も解除する
        /Unit's negative effects that last "through unit's next action" will remain in effect until this status \(Grand Strategy\) is neutralized\./ =>
          'Keeps stat penalties on unit after its action.',
      }.freeze
      CONDITIONS = [
        [/\Aunit is adjacent to an ally with the (?<status>[A-Z][A-Za-z ]+) effect\z/,
         ->(m) { { 'type' => 'near_ally', 'who' => 'unit', 'within' => 1, 'status' => m[:status] } },],
        [/\A2 or more allies with (?<status>[A-Z][A-Za-z ]+) are within (?<n>\d) spaces of unit\z/,
         ->(m) { count('number of allies', { 'who' => 'allies', 'within' => m[:n].to_i, 'status' => m[:status] }, 2) },],
        [/\Aunit can trigger the "unit attacks twice" effect\z/, ->(_) { { 'type' => 'attacks_twice', 'who' => 'unit' } }],
        [/\Aunit's maximum Special cooldown count is reduced\z/, ->(_) { { 'type' => 'special_accelerated', 'who' => 'unit' } }],
        [/\Aunit has already acted\z/, ->(_) { { 'type' => 'acted', 'who' => 'unit' } }],
        [/\Afoe attacks unit before any combat of the phase\z/, ->(_) { { 'type' => 'foe_attacks_first_in_phase' } }],
        [/\Afoe was defeated in combat\z/, ->(_) { { 'type' => 'defeated', 'who' => 'foe' } }],
        [/\A(?:that )?foe's Range = unit's Range\z/, ->(_) { { 'type' => 'same_range' } }],
        [/\A(?<hp>unit's HP ≤ \d+%), if foe initiates combat, and if either that foe's Range = unit's Range or number of ?【?Penalty】? ?effects active on foe excluding stat penalties ≥ (?<n>\d)\z/,
         lambda { |m|
           penalties = { 'type' => 'count_compare', 'expr' => 'number of Penalty effects active on foe, excluding stat penalties',
                         'formula' => { 'statuses' => 'penalty', 'of' => ['foe'] }, 'op' => '≥', 'value' => m[:n].to_i, }
           { 'all' => [Conditions.parse(m[:hp]), { 'type' => 'initiates', 'who' => 'foe' }, { 'any' => [{ 'type' => 'same_range' }, penalties] }] }
         },],
      ].freeze
      NAMES = /【?(?<names>[A-Z][A-Za-z ]+】?, ?【?[A-Z][A-Za-z ]+】?, and ?【?[A-Z][A-Za-z ]+)】?/
      DRAINERS = { 'who' => 'allies', 'map' => true, 'include' => 'unit', 'status' => 'Essence Drain' }.freeze
      EFFECTS = [
        [/\ANeutralizes #{NAMES} effects active on unit\z/o, ->(m) { { 'type' => 'disable_statuses', 'who' => 'unit', 'statuses' => names(m) } }],
        [/\AUnit is excluded from ally (?<a>[A-Z][A-Za-z ]+) and (?<b>[A-Z][A-Za-z ]+) effects calculated using numbers of allies\z/,
         ->(m) { { 'type' => 'not_counted', 'who' => 'unit', 'statuses' => [m[:a], m[:b]] } },],
        [/\AWhen this status \([A-Za-z ]+\) is neutralized, #{NAMES} effects are also neutralized\z/o,
         ->(m) { { 'type' => 'removed_together', 'statuses' => names(m) } },],
        [/\ANeutralizes unit's skills during allies' combat\z/, ->(_) { { 'type' => 'disable_own_skills_in_ally_combat' } }],
        [/\ANeutralizes effects of foe's ?【Foresight Snare】\z/, ->(_) { { 'type' => 'neutralize', 'what' => 'foe_foresight_snare' } }],
        [/\Arestores (?<n>\d+) HP to unit as unit's combat begins\z/i, ->(m) { { 'type' => 'precombat_heal', 'value' => m[:n].to_i } }],
        [/\Acancels foe's attack\z/, ->(_) { { 'type' => 'cancel_attack' } }],
        [/\ANeutralizes damage outside of combat\z/, ->(_) { { 'type' => 'no_damage_outside_combat', 'who' => 'unit' } }],
        [/\AFoes within (?<n>\d) spaces of unit can move to the nearest spaces that are within foe's range from unit\z/,
         ->(m) { { 'type' => 'approached_by_foes', 'within' => m[:n].to_i } },],
        [/\Agrants any ?【?Bonus】? ?effects active on target and foes within (?<n>\d) spaces of target to unit and allies with the Essence Drain effect\z/,
         ->(m) { { 'type' => 'copy_bonuses', 'from' => { 'who' => 'foes', 'include' => 'target', 'within' => m[:n].to_i, 'of' => 'target' }, 'with_stats' => true, 'target' => DRAINERS.dup } },],
        [/\Arestores (?<n>\d+) HP to unit and allies with the Essence Drain effect\z/,
         ->(m) { { 'type' => 'heal', 'value' => m[:n].to_i, 'target' => DRAINERS.dup } },],
        [/\ACanto Control lets unit move (?<near>\d) spaces? with Range = 1 and (?<far>\d) spaces? with Range = 2\z/,
         ->(m) { { 'type' => 'eased_canto_control', 'range_1' => m[:near].to_i, 'range_2' => m[:far].to_i } },],
        [/\APrevents foes from stealing Bonus effects from unit\z/, ->(_) { { 'type' => 'prevent_bonus_theft', 'who' => 'unit' } }],
        [/\AKeeps stat penalties on unit after its action\z/, ->(_) { { 'type' => 'keep_stat_penalties', 'who' => 'unit' } }],
      ].freeze

      module_function

      def normalize(text)
        WORDS.reduce(text) { |result, (from, to)| result.gsub(from, to) }
      end

      def names(match) = match[:names].delete('【】').split(/, (?:and )?/).map(&:strip)

      def count(what, target, value)
        { 'type' => 'count_compare', 'expr' => what, 'formula' => { 'count' => target }, 'op' => '≥', 'value' => value }
      end
    end
  end
end
