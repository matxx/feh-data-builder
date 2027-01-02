# frozen_string_literal: true

module FehDataBuilder
  module Description
    # The notes which add nothing to the data: `{ 'type' => 'reminder', 'text' => <as written> }`. Each of their parts is
    # an explanation, a rule which the game applies to every effect of this kind, or something which is already set on the
    # node (`uses`, `variables`, `max`...). A note with any other part stays a `text`: the engine does not execute its effect.
    module Reminders
      EXPLANATIONS = /\A(?:#{[
        /also activates if conditions are met due to effects after combat/,
        /Skill cannot be inherited/,
        /Ignores reductions to (?:Def|Res) from Special skills(?: like .+)?/,
        /minimum penalty of 1; if unit does not have a Special skill, penalty = 1/,
        /if multiple allies meet the above conditions, only highest value applied/,
        /stacks with other damage reduction effects, like that from ?【Deep Star】/,
        /excludes warp spaces in Rival Domains/,
        /once per map/,
        /If a Divine Vein effect is applied, destroyed, and neutralized at the same time, application, destruction, and neutralization of the effect are processed in order/,
        /(?:(?:this effect|effects that can trigger on turn 2(?: onward)?) )?(?:will )?not (?:trigger )?again for 2 turns after triggering/,
        /once per turn on player phase and enemy phase/,
        /once per turn for the entire map/,
        /only twice per turn for player's whole team/,
        /does not trigger when affected by effects of traps in Aether Raids during Canto/,
        /this effect has priority over other similar effects.*/,
        /if this status and Share Spoils are both active at the same time, they are both treated as having been triggered/,
        /other similar effects aside from Share Spoils are treated as not having triggered/,
        /effect only triggers for player's team once per map/,
        /when this effect triggers, other similar effects granted to allies are considered triggered and vice-versa/,
        /does not prevent effects that designate a specific status to be canceled/,
        /this calculation stacks with other effects that calculate damage at X% such as Potent Follow/,
        /includes effects such as the "once per combat" from Armored Floe and "twice per combat" from Armored Ice Cap/,
        /does not include damage reductions for the "first attack," etc/,
        /rounded down/,
        /triggers only when X ≥ 1/,
        /excluding when deployed as a cohort using Pair Up/,
        /including when (?:unit|unit or ally|they) attacks? twice or performs? a follow-up attack/,
        /does not affect skill effects that trigger based on attribute.*/,
        /Effect only active if team includes three or fewer Mythic Heroes, including unit/,
        /Stacks with effects of skills like Sol/,
        /"max HP before entering battle" means unit's max HP excluding HP increases from.*/,
        /effects that reduce damage during combat do not apply/,
        /excluding certain foes, such as Røkkr/,
        /effects do not stack even if ally conditions overlap/,
        /for staff Assist skills, stat value is determined after Assist skill is used/,
        /(?:once|twice) per combat, excluding area-of-effect Specials/,
        /resets at end of combat/,
        /excluding guaranteed or prevented follow-ups/,
        /calculates each stat independently/,
        /does not stack with (?:other )?non-Special effects that allow unit to survive with 1 HP if foe's attack would reduce (?:unit's )?HP to 0/,
        /Special cooldown charge granted even if foe's attack deals 0 damage/,
        /unless space is impassable terrain/,
        /cannot exceed the foe's maximum Special cooldown/,
        /when an effect such as ?【Feud】 ?is triggered for allies, excluding unit, that effect will also neutralize this skill's.*/,
        # Assists
        /if another effect that grants action to (?:unit|ally) has been activated at the same time, this effect is also considered to have been triggered/,
        /Additional action granted(?: and Isolation inflicted)? once per turn only/,
        /Neither can go above their max HP/,
        /if any/,
        # Duo Skills
        /Allies with Sing or Dance can be granted this effect as well/,
        /If multiple (?:units|allies) meet the (?:above )?conditions, effect will not trigger/,
        /Unit can move 1 extra space even if adjacent ally is not a flying ally/,
        /neutralizes the first applicable ?【Bonus】 ?effects on foe's list of active effects/,
        /Does not neutralize stat bonuses of foes inflicted with Panic/,
        /excludes boosted Special effects from engaging/,
        /for foes who have not yet taken an action in Summoner Duels, instead of inflicting this effect, ends their action immediately/,
        # support partners
        /if support partner(?: other than cavalry with a Range = 2)? is on player team, (?:targets|target ally is) any support partner(?: within \d+ spaces of unit)?/,
        /otherwise, (?:targets|target ally is) (?:any ally|(?:the )?ally with (?:the )?highest (?:max )?(?:HP|Atk|Spd|Def|Res)(?: on player team)?(?: at start of battle)?(?: within \d+ spaces of unit)?(?:, excluding unit(?: and cavalry allies with Range = 2)?)?)/,
        /"at start of battle" excludes increases to (?:HP|Atk|Spd|Def|Res) granted after ally is deployed.*/,
        /if number of allies that qualify ≥ 2, it's treated as though there is no target ally/,
        /if more than one support partner is present, effect is not granted/,
        /if unit is within \d+ spaces of more than one support partner, swap does not occur/,
        /triggers only when unit's Range = 1/,
        /does not trigger when equipped with an area-of-effect Special/,
        /excludes cavalry with Range = 2/,
        /counts as if damage reduction is from a Special/,
        /does not stack with other similar effects/,
        /when this effect triggers, other similar effects granted to unit are considered triggered and vice-versa/,
        /including unit and (?:target|that ally)/,
        /Excludes unit/,
        /Using this skill has no effect on Special cooldown charge.*/,
        # movement
        /(?:in either case, )?[dD]oes not affect foes with Pass skills(?: or warp effects from structures, like camps and fortresses in Rival Domains)?/,
        /that turn only/,
        # Styles
        /unit cannot attack (?:adjacent foes|foes 2 spaces away)/,
        /Røkkr take at least 1 damage/,
        /This changes unit's and foe's weapon-triangle-advantage state by one stage.*/,
        # Savior
        /triggers only if unit is not equipped with a skill that can trigger (?:the|another) Savior effect/,
        /if unit is granted multiple statuses that enable ?["【]Savior["】] ?effects to trigger, ?【?Savior】? ?will not trigger/,
        /Only the Undefended status is neutralized, does not neutralize effects such as.*/,
        /excluding when (?:unit's Savior effect triggers|foe triggers "Savior")/,
        /if unit triggers Savior, value is treated as \d+/,
        /only highest value applied/,
        /does not stack/,
        /moving over (?:this|these) spaces? costs \+1 movement/,
        /does not apply to "cannot be slowed by terrain" effects/,
        /movement cost cannot exceed unit's allowed movement/,
        # Canto
        /this effect is not treated as an Assist skill(?:, nor is it treated as a Sing or Dance skill)?/,
        /if similar effects are active, this effect does not trigger/,
        /if a skill (?:not )?belonging to that ally triggers an effect that grants (?:them|that ally) another action\b.*/,
        /granted bonuses exclude stat bonuses inverted by Panic/,
        # experience and points
        /using this skill has no effect on Special cooldown charge and unit does not gain EXP or SP/,
        /If the Turn Limit is \d+, it will increase to \d+, etc/,
        /Does not affect structures that cannot be destroyed/,
        /Destroyed defensive structures are not counted/,
        /Cannot exceed the unit's maximum Special cooldown/,
        /If False Start is inflicted at the same time that start-of-turn effects trigger for the opponent\b.*/,
        /"?first attack"? normally means.*/,
        /Combos with Phantom (?:Spd|Res)/,
        /Calculates reduction before combat/,
        /Bonus granted to unit even if no allies are within \d spaces/,
        /If that ally does not have a Special skill, this skill has no effect/,
        /Neutralizes Special cooldown count reductions after combat, but skills that Accelerate and Slow Specials? are still effective/,
        /If unit and foe both have this weapon equipped, effect is calculated first for whoever initiates combat/,
        /Ignores reductions to Res from Special skills/,
        /If area-of-effect Special triggers outside of combat, checks stats and conditions for damage reduction at time of trigger and again at start of combat/,
        # Petrify
        /Specified stats: Turn 1 = HP, .*/,
        /from skills like Fortify, Rally, etc/,
        /otherwise, unit reverts/,
        /excluding unit/,
        /bonuses converted into penalties/,
        /Even though the effect is neutralized, the Panic status remains.*/,
        /calculates each stat (?:bonus|penalty) independently/,
        /excluding effects from ?【Phantom】/,
        /does not apply to impassable terrain/,
        /including (?:from )?area-of-effect Specials/,
        /triggers after effects that deal damage as combat begins/,
        /(?:does not apply to|excludes) ?【?Penalty】? effects (?:that are|being) applied at the same time/,
        /neutralizes the first applicable Penalty effects on unit's or ally's list of active effects/,
        /even if foe initiates combat, unit attacks twice/,
        /triggers even if 0 damage is dealt/,
        /cannot exceed (?:the )?foe's maximum Special cooldown/,
        /max \d+%/,
        /unit's Atk (?:minus|-) foe's Def or Res/,
        /Higher-scoring opponents will appear.*/,
        # Divine Veins
        /exclud(?:es|ing) spaces (?:adjacent to or occupied by unit or target ally, spaces )?(?:occupied by a foe|(?:with|that have had) ?【Divine Vein).*/,
        /with 1 HP/,
        /does not affect units with Pass skills or warp effects from structures like camps and fortresses in Rival Domains/,
        /will not reduce foe's HP below 1/,
        /effects that reduce damage "during combat" do not apply/,
        /excluding Røkkr area-of-effect Specials/,
        /including an area-of-effect Special triggered by unit; excluding Røkkr area-of-effect Specials/,
        /including target; including foes dealt 0 damage/,
        /including when dealing damage with (?:a Special triggered before combat|an area-of-effect Special)(?:, in which case X is calculated using HP before Special triggers)?/,
        /This skill grants max of ?【Great Talent】 ?\+\d+(?: for unit and ?【Great Talent】 ?\+\d+ for allies)?/,
        /"at start of battle" excludes increases to (?:HP|Atk|Spd|Def|Res) granted after (?:unit|foe) is deployed.*/,
        /otherwise, targets ally with highest max (?:HP|Atk|Spd|Def|Res) on player team at start of battle, excluding unit: "at start of battle" excludes increases to.*/,
        /calculates damage from staff after combat damage is added/,
        /for effects that grant "unit attacks twice," it means the first and second strikes/,
        /treated as Warp movement/,
        /stacks with similar skills/,
        /calculates each stat bonus and penalty independently/,
        /will not reduce unit's HP below 1/,
        /does not stack even if effect ranges of unit and ally overlap/,
        /max = unit's Special cooldown count value at start of combat/,
        /if another effect that grants action to target ally has been activated at the same time, this effect is also considered to have been triggered/,
        /by any source, including other skills/,
        /when any other such effect triggers, this effect will trigger too/,
        /Spd must be ≥ 25 to make a follow-up attack/,
        /this effect will not trigger again for 2 turns after triggering and does not trigger when affected by effects of traps in Aether Raids during Canto/,
        /does not apply to Bonus effects being applied at the same time/,
        /neutralizes the first applicable Bonus effects on foe's list of active effects/,
        /Bonus granted to unit even if no allies are adjacent/,
        /This skill is treated as a Rally Assist skill/,
        /neutralizes the first applicable ?【?Penalty】? ?effects on unit's list of active effects/,
        /excluding penalties inflicted at (?:the )?start of (?:the same )?turn/,
        /(?:(?:if the "calculates damage from staff like other weapons" effect is (?:neutralized|not active), )?damage from staff is calculated after combat damage is added)/,
        /even if foe initiates combat/,
        /(?:calculates each stat penalty independently; )?(?:for )?example[,:]\s.*/,
        /excluding damage dealt to Røkkr/,
        /calculates each stat bonus independently at start of combat/,
        /if unit's stat is highest, unit's stat will decrease/,
        /does not trigger when unit is equipped with "Savior" effects other than ?【P Save】/,
        /no effect on Special cooldown counts already at maximum/,
        /does not (?:apply to|convert|neutralize) ?(?:【?Bonus】? ?effects|bonuses)(?: that are)? applied at the same time/,
        /"follow-up attack" normally means only the second strike/,
        /for effects that grant "unit attacks twice," it means the third and fourth strikes/,
        /still inflicts penalty on foe even if foe triggers an effect that neutralizes penalties during combat/,
        /if another effect that grants additional action to unit has been triggered at the same time, this effect is also considered to have been triggered/,
        /does not stack even if effect ranges of unit and target overlap/,
        /including target ally/,
        /excluding stat bonuses/,
        /"follow-up attack" normally means the second strike/,
        /for standard attacks, "first attack" means only the first strike/,
        /Vantage, Desperation, etc/,
        /excludes Bonus effects being applied at the same time/,
        /excluding Bonus effects being granted at the same time/,
        /including damage dealt by Specials before combat/,
        /not affected by movement-obstruction effects from skills/,
        # Foresight Snare
        /These effects? trigger after Aether Raids traps but before Savior/,
        /does not trigger in Pawns of Loki/,
        /except for in Summoner Duels and Pawns of Loki/,
        # Feud
        /excluding unit's/,
        /excluding (?:bonuses granted|penalties inflicted) at the start of the same turn/,
        /excluding target/,
        /includes combat instances unit does not participate in/,
        /battles on player phase and on enemy phase are counted separately/,
        /does not include this current combat instance/,
        /does not neutralize effects from Aether Raid structures or the special slot/,
        /healing does not stack if triggered more than once per combat/,
      ].map(&:source).join('|')})\z/i

      # what a sentence of its own tells: `{ 'rule' => 'reminder', 'text' => <as written> }`
      RULES = /\A(?:#{[
        /While unit (?:lives|survives)(?:, all| and uses) .+ gets? \d(?:\.\d)?x (?:EXP|SP)(?: after combat or after using (?:a )?healing Assist skills?)?/,
        /While unit survives, gets 1\.5x \S+ from a Training Tower map/,
        /If unit is 5★(?:, | and )level 40\b.* treats unit's stats as \d+ in modes like Arena/,
      ].map(&:source).join('|')})\z/i

      LIMIT = /\A(?:max|min):? \+?\d+%?(?:, (?:max|min):? \d+%?)?\z/i
      # read by `NoteData`
      DEFINITION = /\b[ABXYZ] ?= |\Acalculates [XYZ] based on /i
      TABLE_ROW = /grants \+\d+\z/
      DATA = /\A(?:#{[
        /(?:only triggers |triggers only |up to )?(?:once|twice) per (?:combat|turn)/,
        /.*, (?:then the )?(?:value|[XYZ]) is treated as \d+/,
        /(?:if .+|otherwise), max \d+%?/,
        # `five or more times grants +7, four times grants +6`
        /(?:(?:and )?\w+ (?:or (?:more|fewer) )?times? grants \+\d+(?:, max)?(?:, |\z))+/,
      ].map(&:source).join('|')})\z/i

      module_function

      def call(parsed)
        NoteData.each_node(parsed) do |node|
          next unless node.is_a?(Hash)

          node['rule'] = 'reminder' if node['rule'] == 'text' && rule?(node['text'])
          next unless node['notes'].is_a?(Array)

          limited = limited?(node)
          node['notes'] = node['notes'].map { |note| read(note, limited) }
        end
        parsed
      end

      def rule?(text)
        [RULES, EXPLANATIONS].any? { |pattern| pattern.match?(text.delete_suffix('.')) }
      end

      def read(note, limited)
        text = note.is_a?(String) ? note : (note['text'] if note['type'] == 'text')
        return note unless text

        { 'type' => reminder?(text, limited) ? 'reminder' : 'text', 'text' => text }
      end

      def reminder?(text, limited)
        return true if EXPLANATIONS.match?(text.delete_suffix('.'))

        patterns = [EXPLANATIONS, DATA]
        defines = DEFINITION.match?(text)
        patterns.push(DEFINITION, TABLE_ROW) if defines
        patterns << LIMIT if defines || limited
        NoteTypes.parts(text).all? { |part, _separator| patterns.any? { |pattern| pattern.match?(part.delete_suffix('.')) } }
      end

      # a limit is set on the amount it follows; the one of a sentence, on its last effect
      def limited?(node)
        clauses = [node, *Array(node['also']).last(1)].grep(Hash)
        [node, *clauses.flat_map { |clause| Array(clause['effects']).last(1) }].any? { |effect| limit?(effect) }
      end

      def limit?(effect)
        amounts = [effect['value'], effect['percent'], *Array(effect['items']).grep(Hash).map { |item| item['value'] }]
        amounts.grep(Hash).any? { |value| value.key?('max') || value.key?('min') }
      end
    end
  end
end
