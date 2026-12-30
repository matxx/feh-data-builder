# frozen_string_literal: true

module FehDataBuilder
  module Description
    # The conditions of an `If ...,` clause.
    #
    # Conditions joined by `or` / `and` become `{ 'any' => [...] }` / `{ 'all' => [...] }`
    # when every part is understood; otherwise the whole clause stays text.
    module Conditions
      include Vocabulary

      WHO = '(?<who>unit|foe|target|target ally|ally)'
      STAT = '(?:Atk|Spd|Def|Res)'
      COMPARE = '(?<op>≥|≤|=|>|<)'
      # the subject an elided condition borrows: `unit initiates combat or is within 2 spaces of an ally`
      SUBJECT = /\A(?:unit or ally|target ally|unit|foe|target)\b/
      GRAMMAR = [
        *Synonyms::CONDITION_GRAMMAR,
        *Equivalents::CONDITION_GRAMMAR,
        *Paraphrases::CONDITION_GRAMMAR,
        *Expressions::CONDITION_GRAMMAR,
        *Idioms::CONDITION_GRAMMAR,
        *Restatements::CONDITION_GRAMMAR,
        *Rewordings::CONDITION_GRAMMAR,
        *Variants::CONDITION_GRAMMAR,
        *Uniques::CONDITIONS,
        *Savior::CONDITIONS,
        *Dragonflowers::CONDITIONS,
        *Partners::CONDITIONS,
        *Engage::CONDITIONS,
        *Duo::CONDITIONS,
        *Styles::CONDITIONS,
        *Statuses::CONDITIONS,
        *OnMap::CONDITIONS,
        *Raids::CONDITIONS, *Remainders::CONDITIONS, *Refines::CONDITIONS,
        *Cadenza::CONDITIONS,
        [/\A#{WHO} initiate(?:s|d) combat\z/o, ->(m) { { 'type' => 'initiates', 'who' => m[:who] } }],
        [/\A#{WHO}'s HP #{COMPARE} (?<value>\d+)%(?<start> at start of combat)?\z/o,
         ->(m) { compare('hp_percent', m) },],
        [/\Aan ally's HP #{COMPARE} (?<value>\d+)%\z/o, ->(m) { { 'type' => 'any_ally_hp', 'op' => m[:op], 'value' => m[:value].to_i } }],
        [/\A#{WHO}'s HP is (?<full>not )?full\z/o,
         ->(m) { { 'type' => 'hp_full', 'who' => m[:who], 'full' => m[:full].nil? } },],
        [/\A#{WHO}'s (?<stat>HP|Atk|Spd|Def|Res) #{COMPARE} (?<other>unit|foe|target ally)'s (?<stat2>HP|Atk|Spd|Def|Res)(?:(?<sign>[+-])(?<plus>\d+))?\z/o,
         ->(m) { stat_compare(m) },],
        [/\Afoe's Def ≥ foe's Res at start of combat\z/,
         lambda { |_|
           { 'type' => 'stat_compare', 'who' => 'foe', 'stat' => 'def', 'op' => '≥', 'other' => 'foe', 'other_stat' => 'res', 'at' => 'start_of_combat' }
         },],
        [/\Acombat target's Def > foe's Def\z/,
         ->(_) { { 'type' => 'stat_compare', 'who' => 'combat_target', 'stat' => 'def', 'op' => '>', 'other' => 'foe', 'other_stat' => 'def' } },],
        [/\A#{WHO}'s Range = (?<range>\d)\z/o, lambda { |m|
          { 'type' => 'range', 'who' => m[:who].tr(' ', '_'), 'range' => m[:range].to_i }
        },],
        [/\A#{WHO} is (?:adjacent to|within (?<spaces>\d+) spaces of) an? (?<move>infantry|armored|cavalry|flying) ally\z/o,
         ->(m) { { 'type' => 'near_ally', 'who' => m[:who], 'within' => (m[:spaces] || 1).to_i, 'move' => m[:move] } },],
        [/\A#{WHO} is within (?<spaces>\d+) spaces of an ally\z/o,
         ->(m) { { 'type' => 'near_ally', 'who' => m[:who], 'within' => m[:spaces].to_i } },],
        [/\A#{WHO} is not within (?<spaces>\d+) spaces of an ally\z/o,
         ->(m) { { 'type' => 'near_ally', 'who' => m[:who], 'within' => m[:spaces].to_i, 'negated' => true } },],
        [/\A#{WHO} is adjacent to an ally\z/o, ->(m) { { 'type' => 'near_ally', 'who' => m[:who], 'within' => 1 } }],
        [/\A#{WHO} is not adjacent to an ally\z/o,
         ->(m) { { 'type' => 'near_ally', 'who' => m[:who], 'within' => 1, 'negated' => true } },],
        [/\A(?:unit or foe's|unit's or foe's) Special is ready,? or (?:if )?(?:unit's or foe's Special )?triggered before or during this combat\z/,
         ->(_) { { 'type' => 'special_ready_or_triggered', 'who' => 'unit_or_foe' } },],
        [/\A(?<keyword>Bonus|Penalty) (?:is|effects are) active on #{WHO}\z/o,
         ->(m) { { 'type' => 'status_active', 'who' => m[:who], 'status' => m[:keyword] } },],
        [/\A(?<keyword>#{KEYWORD}) ?(?:is|effects are) active on #{WHO}\z/o,
         ->(m) { { 'type' => 'status_active', 'who' => m[:who], 'status' => Vocabulary.keyword(m[:keyword]) } },],
        [/\A(?<status>#{KEYWORD}) is inflicted on (?<who>unit|foe)\z/o,
         ->(m) { { 'type' => 'status_active', 'who' => m[:who], 'status' => Vocabulary.keyword(m[:status]) } },],
        [/\A#{WHO} is inflicted with (?<status>Panic)\z/o, ->(m) { { 'type' => 'status_active', 'who' => m[:who], 'status' => m[:status] } }],
        [/\A#{WHO} transforms\z/o, ->(m) { { 'type' => 'transforms', 'who' => m[:who] } }],
        [/\A#{WHO} is transformed\z/o, ->(m) { { 'type' => 'transforms', 'who' => m[:who] } }],
        [/\A#{WHO} uses (?<weapons>(?:(?! is )[a-z ,])+?)(?: weapons?| attacks?)?\z/o,
         ->(m) { { 'type' => 'weapon', 'who' => m[:who], 'weapons' => list(m[:weapons]) } },],
        [/\A#{WHO} is (?<move>infantry|armored|cavalry|flying)\z/o,
         ->(m) { { 'type' => 'move', 'who' => m[:who], 'move' => m[:move] } },],
        [/\Aunit is within (?<spaces>\d+) spaces of a beast or dragon ally\z/,
         ->(m) { { 'type' => 'near_ally', 'who' => 'unit', 'within' => m[:spaces].to_i, 'kinds' => %w[beast dragon] } },],
        [/\Aunit is within (?<spaces>\d+) spaces of any allies from a different title than unit\z/,
         ->(m) { { 'type' => 'near_ally', 'who' => 'unit', 'within' => m[:spaces].to_i, 'different_title' => true } },],
        [/\Anumber of adjacent allies other than beast or dragon allies #{COMPARE} (?<value>\d+)\z/o,
         ->(m) { { 'type' => 'adjacent_allies', 'op' => m[:op], 'value' => m[:value].to_i, 'other_than' => %w[beast dragon] } },],
        [/\A#{WHO} is adjacent to only beast or dragon allies\z/o, lambda { |m|
          { 'type' => 'only_beast_dragon_adjacent', 'who' => m[:who] }
        },],
        [/\A#{WHO} is not adjacent to any ally\z/o,
         ->(m) { { 'type' => 'near_ally', 'who' => m[:who], 'within' => 1, 'negated' => true } },],
        [/\A#{WHO} is within (?<spaces>\d+) spaces of a foe\z/o,
         ->(m) { { 'type' => 'near_foe', 'who' => m[:who], 'within' => m[:spaces].to_i } },],
        [/\Athere is an ally within (?<rows>\d+) rows or (?<columns>\d+) columns centered on unit\z/,
         lambda { |m|
           { 'type' => 'near_ally', 'who' => 'unit', 'rows' => m[:rows].to_i, 'columns' => m[:columns].to_i }
         },],
        [/\Athere is an ally within (?<columns>\d+) columns or (?<rows>\d+) rows centered on unit\z/,
         ->(m) { { 'type' => 'near_ally', 'who' => 'unit', 'rows' => m[:rows].to_i, 'columns' => m[:columns].to_i } },],
        [/\Aunit and foe are (?<color>colorless)\z/,
         ->(m) { { 'all' => %w[unit foe].map { |who| { 'type' => 'color', 'who' => who, 'color' => m[:color] } } } },],
        [/\A#{WHO}'s (?<stat>Atk|Spd|Def|Res) at (?:the )?start of (?<at>battle|combat) #{COMPARE} (?<value>\d+)\z/o,
         lambda { |m|
           { 'type' => 'stat_threshold', 'who' => m[:who], 'stat' => Vocabulary.stats(m[:stat]).first, 'op' => m[:op],
             'value' => m[:value].to_i, 'at' => "start_of_#{m[:at]}", }
         },],
        [/\A#{WHO}'s (?<stat>Atk|Spd|Def|Res) at start of combat #{COMPARE} (?<other>unit|foe)'s (?<stat2>Atk|Spd|Def|Res)(?:(?<sign>[+-])(?<plus>\d+))?\z/o,
         ->(m) { stat_compare(m).merge('at' => 'start_of_combat') },],
        [/\Aunit has already acted at least once on the current turn\z/, ->(_) { { 'type' => 'acted_this_turn', 'who' => 'unit' } }],
        [/\A(?<status>Foresight Snare) is active on #{WHO}\z/o,
         ->(m) { { 'type' => 'status_active', 'who' => m[:who], 'status' => m[:status] } },],
        [/\Aunit has an area-of-effect Special equipped\z/, ->(_) { { 'type' => 'aoe_special', 'who' => 'unit' } }],
        [/\Aunit has a Special that triggers when unit attacks(?: \(excluding area-of-effect Specials\))? ?(?:equipped)?\z/,
         ->(_) { { 'type' => 'can_trigger_special', 'who' => 'unit' } },],
        [/\Aunit initiates combat against an? (?<color>red|blue|green|colorless) foe\z/,
         ->(m) { { 'all' => [{ 'type' => 'initiates', 'who' => 'unit' }, { 'type' => 'foe_kind', 'kinds' => [m[:color]] }] } },],
        [/\A#{WHO} does not trigger the "(?:unit |foe )?attacks twice" effect\z/o,
         ->(m) { { 'type' => 'attacks_twice', 'who' => m[:who], 'negated' => true } },],
        [/\A(?:the )?(?:number of spaces|distance) from unit's space to foe's space #{COMPARE} (?<n>\d+)\z/o,
         ->(m) { { 'type' => 'distance', 'op' => m[:op], 'spaces' => m[:n].to_i } },],
        [/\Ait is unit's first(?<second> or second)? combat (?:this turn initiated by foe|initiated by foe this turn) where (?<rest>the number of spaces .+)\z/,
         lambda { |m|
           space = read_atom(m[:rest])
           within = space['spaces'] if space && space['op'] == '≤'
           { 'all' => [{ 'type' => 'first_combat_of_turn', 'who' => 'unit', 'by' => 'foe', 'count' => m[:second] && 2, 'within' => within }.compact, space] }
         },],
        [/\A(?:the )?number of spaces from start position to end position #{COMPARE} (?<n>\d+)\z/o,
         ->(m) { { 'type' => 'spaces_moved', 'who' => 'unit', 'op' => m[:op], 'value' => m[:n].to_i } },],
        [/\Aunit is within (?<spaces>\d+) spaces of an ally with (?:the )?(?<status>#{KEYWORD}) ?effect active\z/o,
         ->(m) { { 'type' => 'near_ally', 'who' => 'unit', 'within' => m[:spaces].to_i, 'status' => Vocabulary.keyword(m[:status]) } },],
        [/\A#{WHO} is (?<kinds>[a-z]+(?:, [a-z]+)*,? or [a-z]+)\z/o, ->(m) { kinds(m[:who], list(m[:kinds])) }],
        [/\A(?:the )?number of allies adjacent to unit #{COMPARE} (?<value>\d+)\z/o,
         ->(m) { { 'type' => 'adjacent_allies', 'op' => m[:op], 'value' => m[:value].to_i } },],
        [/\A(?:it is )?turns (?<from>\d+) through (?<to>\d+)\z/,
         ->(m) { { 'all' => [['≥', m[:from]], ['≤', m[:to]]].map { |op, n| { 'type' => 'turn', 'op' => op, 'value' => n.to_i } } } },],
        [/\A(?:it is |used on )turn (?<n>\d+) onward\z/, ->(m) { { 'type' => 'turn', 'op' => '≥', 'value' => m[:n].to_i } }],
        [/\Atarget is an (?<move>infantry) or (?<move2>flying) ally\z/,
         ->(m) { { 'any' => [m[:move], m[:move2]].map { |move| { 'type' => 'move', 'who' => 'target_ally', 'move' => move } } } },],
        [/\Aany space within (?<spaces>\d+) spaces of (?<who>unit or foe|unit) has a Divine Vein effect applied(?<defensive>, is defensive terrain)?,? or counts as difficult (?:terrain, excluding impassable terrain|or impassable terrain for units other than flying)\z/,
         lambda { |m|
           { 'type' => 'near_terrain', 'who' => m[:who].tr(' ', '_'), 'within' => m[:spaces].to_i,
             'terrain' => m[:defensive] ? %w[vein difficult defensive impassable] : %w[vein difficult], }
         },],
        [/\A#{WHO} is in a space where (?<own>allied|a) ?【?Divine Vein(?: \((?<vein>\w+)\)】?| effect) ?is applied\z/o,
         ->(m) { { 'type' => 'on_vein', 'who' => m[:who], 'vein' => m[:vein], 'by' => m[:own] == 'allied' ? 'unit' : nil }.compact },],
        [/\Aunit's space has (?<no>no|a) Divine Vein effect applied by unit's team(?: after combat)?\z/,
         ->(m) { { 'type' => 'on_vein', 'who' => 'unit', 'by' => 'unit', 'negated' => m[:no] == 'no' || nil }.compact },],
        [/\Athere is no ?#{Veins::NAME} ?currently applied by unit or allies\z/o,
         ->(m) { { 'type' => 'no_vein', 'veins' => [m[:vein]] } },],
        [/\Athere are no Divine Vein ice effects \(such as Ice or Icicle\) currently applied by unit or allies\z/,
         ->(_) { { 'type' => 'no_vein', 'veins' => %w[Ice Icicle] } },],
        [/\Aunit has entered combat during the current turn\z/, ->(_) { { 'type' => 'entered_combat_this_turn', 'who' => 'unit' } }],
        [/\A#{WHO}'s HP #{COMPARE} (?<value>\d+)% after start-of-turn healing and damage effects are applied\z/o,
         ->(m) { compare('hp_percent', { who: m[:who], op: m[:op], value: m[:value], start: nil }).merge('at' => 'after_start_of_turn') },],
        [/\A#{WHO} has (?<what>bonuses|penalties)\z/o, ->(m) { { 'type' => "has_#{m[:what]}", 'who' => m[:who] } }],
        [/\A#{WHO} can make a follow-up attack\z/o, ->(m) { { 'type' => 'can_follow_up', 'who' => m[:who] } }],
        [/\A#{WHO} cannot (?:perform|make) a follow-up attack\z/o, ->(m) { { 'type' => 'can_follow_up', 'who' => m[:who], 'negated' => true } }],
        # neither of them
        [/\A#{WHO} cannot perform (?:a )?follow-up and attack twice\z/o,
         lambda { |m|
           { 'all' => [{ 'type' => 'can_follow_up', 'who' => m[:who], 'negated' => true },
                       { 'type' => 'attacks_twice', 'who' => m[:who], 'negated' => true },] }
         },],
        [/\A#{WHO} does not have a Special skill\z/o, ->(m) { { 'type' => 'has_special', 'who' => m[:who], 'negated' => true } }],
        [/\A#{WHO} has weapon-triangle (?<what>advantage|disadvantage)\z/o, lambda { |m|
          { 'type' => "triangle_#{m[:what]}", 'who' => m[:who] }
        },],
        [/\A(?<who>unit|foe|unit or foe) initiates combat after moving to a different space\z/,
         ->(m) { { 'type' => 'initiates_after_moving', 'who' => m[:who] } },],
        [/\A#{WHO}'s HP > 1 and foe would reduce (?:unit's|ally's) HP to 0(?: during combat)?\z/o, lambda { |m|
          { 'type' => 'would_die', 'who' => m[:who] }
        },],
        [/\A#{WHO} is defeated in combat\z/o, ->(m) { { 'type' => 'defeated', 'who' => m[:who] } }],
        [/\AAn? Assist skill is used\z/i, ->(_) { { 'type' => 'assist_used', 'kinds' => ['any'] } }],
        [/\Aa skill compares unit's (?<stat>Atk|Spd|Def|Res) to (?:a )?foe(?:'s)? or ally's (?:Atk|Spd|Def|Res)\z/,
         ->(m) { { 'type' => 'stat_check', 'stat' => Vocabulary.stats(m[:stat]).first } },],
        [/\A(?<who>unit|unit's or foe|foe)'s Special is ready or (?:unit's Special )?triggered(?: before or during this combat)?\z/,
         ->(m) { { 'type' => 'special_ready_or_triggered', 'who' => m[:who].sub("unit's or foe", 'unit_or_foe') } },],
        [/\A(?:(?<who>unit|foe)'s )?Special triggers before or during combat\z/,
         ->(m) { { 'type' => 'special_ready_or_triggered', 'who' => m[:who] || 'unit' } },],
        [/\Aally within (?<spaces>\d+) spaces of unit initiates combat\z/, ->(m) { { 'type' => 'ally_initiates', 'within' => m[:spaces].to_i } }],
        [/\A#{WHO} is (?<n>\d) spaces from (?:unit|foe)\z/o, ->(m) { { 'type' => 'distance', 'who' => m[:who], 'spaces' => m[:n].to_i } }],
        [/\A#{WHO} does not use (?<weapons>[a-z ,]+?)\z/o, ->(m) { { 'type' => 'weapon', 'who' => m[:who], 'weapons' => list(m[:weapons]), 'negated' => true } }],
        [/\A#{WHO} deals damage to (?:foe|unit) using a Special\z/o, ->(m) { { 'type' => 'special_damage_dealt', 'who' => m[:who] } }],
        [/\A#{WHO}'s attack can trigger (?:unit|foe|ally)'s Special\z/o, ->(m) { { 'type' => 'can_trigger_special', 'who' => m[:who] } }],
        [/\A(?<who>ally|unit's or foe)'s attack can trigger (?:unit|ally)'s Special\z/,
         ->(m) { { 'type' => 'can_trigger_special', 'who' => m[:who].sub("unit's or foe", 'unit_or_foe') } },],
        [/\A#{WHO}'s max Special cooldown count value #{COMPARE} (?<value>\d+)\z/o,
         ->(m) { { 'type' => 'max_cooldown', 'who' => m[:who], 'op' => m[:op], 'value' => m[:value].to_i } },],
        [/\Ait is unit's first combat (?:initiated by (?:foe|unit) or first combat initiated by (?:unit|foe) that turn|in player phase or enemy phase)\z/,
         ->(_) { { 'type' => 'first_combat_of_turn' } },],
        [/\Ait is (?<who>unit's or ally's|foe's) first combat (?:they initiate|initiated against them) this turn\z/,
         ->(m) { { 'type' => 'first_combat_of_turn', 'who' => m[:who] == "foe's" ? 'foe' : 'unit_or_ally', 'by' => 'unit' } },],
        [/\A(?:it is |during )?unit's first combat initiated by (?<by>foe|unit)(?: (?:that|this|each) turn)?\z/,
         ->(m) { { 'type' => 'first_combat_of_turn', 'who' => 'unit', 'by' => m[:by] } },],
        [/\A#{WHO}'s (?<stats>#{STAT} ?\+ ?#{STAT}) #{COMPARE} (?<other>unit|foe)'s (?<stats2>#{STAT} ?\+ ?#{STAT})(?: ?(?<sign>[+-]) ?(?<plus>\d+))?\z/o,
         ->(m) { stat_sum_compare(m) },],
        [/\A(?:the )?number of (?<what>.+?) (?:is )?#{COMPARE} (?<value>\d+)\z/o, ->(m) { count_compare(m[:what], m[:op], m[:value]) }],
        [/\Athere are (?<value>\d+) or more (?<what>.+)\z/, ->(m) { count_compare(m[:what], '≥', m[:value]) }],
        [/\A#{WHO} is (?<move>infantry|armored|cavalry|flying) or (?<move2>infantry|armored|cavalry|flying)\z/o,
         ->(m) { { 'any' => [m[:move], m[:move2]].map { |move| { 'type' => 'move', 'who' => m[:who], 'move' => move } } } },],
        [/\Aunit has not used or been the target of an Assist skill during the current turn\z/, ->(_) { { 'type' => 'no_assist_this_turn' } }],
        [/\Adefending in Aether Raids, at the start of enemy turn 1, if (?:conditions for transforming are met|unit can transform)\z/,
         ->(_) { { 'type' => 'aether_raids_defense_transform' } },],
        [/\A#{WHO} is within (?<spaces>\d+) spaces of an ally with HP #{COMPARE} (?<value>\d+)%\z/o,
         ->(m) { { 'type' => 'near_ally', 'who' => m[:who], 'within' => m[:spaces].to_i, 'ally_hp' => { 'op' => m[:op], 'value' => m[:value].to_i } } },],
        [/\ACanto has already been triggered(?: by (?<who>target ally|unit))?\z/, ->(m) { { 'type' => 'canto_triggered', 'who' => (m[:who] || 'unit').tr(' ', '_') } }],
        [/\A#{WHO} triggers the "(?:unit |foe )?attacks twice" effect\z/o, ->(m) { { 'type' => 'attacks_twice', 'who' => m[:who] } }],
        [/\Afoe in combat is an? (?<kinds>[a-z ,]+?) foe\z/, ->(m) { { 'type' => 'foe_kind', 'kinds' => list(m[:kinds]) } }],
        [/\Ain combat against an? (?<what>[a-z]+) foe(?: or (?<what2>[a-z]+) foe)?\z/, ->(m) { { 'type' => 'foe_kind', 'kinds' => [m[:what], m[:what2]].compact } }],
        [/\Ait is an (?<parity>odd|even)-numbered turn\z/, ->(m) { { 'type' => "#{m[:parity]}_turn" } }],
        [/\A#{WHO} (?:uses|has used|used) an Assist skill on the current turn\z/o, ->(m) { { 'type' => 'assist_used_this_turn', 'who' => m[:who] } }],
        [/\A#{WHO} entered combat on the current turn\z/o, ->(m) { { 'type' => 'entered_combat_this_turn', 'who' => m[:who] } }],
        [/\Athis Special is triggered\z/, ->(_) { { 'type' => 'special_triggers', 'who' => 'unit' } }],
        [/\A(?:unit's )?conditions for transforming are met\z/, ->(_) { { 'type' => 'can_transform' } }],
        [/\Aany foe is within (?<rows>\d+) (?:rows or \d+ columns|columns or \d+ rows) centered on unit\z/,
         ->(m) { { 'type' => 'near_foe', 'who' => 'unit', 'rows' => m[:rows].to_i, 'columns' => m[:rows].to_i } },],
        [/\A(?<who>unit's or ally's|ally's) (?<stat>Atk|Spd|Def|Res) #{COMPARE} (?<other>foe)'s (?<stat2>Atk|Spd|Def|Res)(?:(?<sign>[+-])(?<plus>\d+))?\z/o,
         ->(m) { stat_compare(m).merge('who' => m[:who] == "ally's" ? 'ally' : 'unit_or_ally') },],
        [/\Atarget ally has already acted\z/, ->(_) { { 'type' => 'acted', 'who' => 'target_ally' } }],
        [/\Atarget ally can take an action\z/, ->(_) { { 'type' => 'acted', 'who' => 'target_ally', 'negated' => true } }],
        [/\A#{WHO} does not have Sing or Dance\z/o,
         ->(m) { { 'type' => 'assist_equipped', 'who' => m[:who].tr(' ', '_'), 'kinds' => %w[Sing Dance], 'negated' => true } },],
        [/\A#{WHO} is equipped with (?<kinds>.+?) as an Assist skill\z/o,
         ->(m) { { 'type' => 'assist_equipped', 'who' => m[:who], 'kinds' => m[:kinds].split(' or ') } },],
        [/\A#{WHO}'s (?<stat>Atk|Spd|Def|Res) #{COMPARE} (?<value>\d+)(?: at (?:the )?start of (?<at>battle|combat))?\z/o,
         ->(m) { { 'type' => 'stat_threshold', 'who' => m[:who], 'stat' => Vocabulary.stats(m[:stat]).first, 'op' => m[:op], 'value' => m[:value].to_i, 'at' => m[:at] && "start_of_#{m[:at]}" }.compact },],
        [/\A#{WHO} has any ?(?<keyword>#{KEYWORD}) ?effects active\z/o,
         ->(m) { { 'type' => 'status_active', 'who' => m[:who], 'status' => Vocabulary.keyword(m[:keyword]) } },],
        [/\A#{WHO} was attacked by foe\z/o, ->(m) { { 'type' => 'attacked_by_foe', 'who' => m[:who] } }],
        [/\Aany foes? within (?<rows>\d+) rows or \d+ columns centered on unit ha(?:ve|s) (?<stat>Atk|Spd|Def|Res|HP) #{COMPARE} unit's (?:Atk|Spd|Def|Res|HP)(?:(?<sign>[+-])(?<n>\d+))?\z/o,
         ->(m) { { 'type' => 'foe_in_area_stat', 'rows' => m[:rows].to_i, 'stat' => Vocabulary.stats(m[:stat]).first, 'op' => m[:op], 'plus' => (m[:n].to_i * (m[:sign] == '-' ? -1 : 1)) } },],
        [/\Aany foe's (?<stat>Atk|Spd|Def|Res|HP) #{COMPARE} unit's (?:Atk|Spd|Def|Res|HP)(?:(?<sign>[+-])(?<n>\d+))? and that foe is adjacent to another foe\z/o,
         ->(m) { { 'type' => 'foe_stat_adjacent_foe', 'stat' => Vocabulary.stats(m[:stat]).first, 'op' => m[:op], 'plus' => (m[:n].to_i * (m[:sign] == '-' ? -1 : 1)) } },],
        [/\Aa bonus granted by a skill like Rally or Hone is active on unit\z/, ->(_) { { 'type' => 'rally_bonus_active', 'who' => 'unit' } }],
        [/\A(?:unit's )?Special cooldown count is at its maximum value after combat\z/, ->(_) { { 'type' => 'special_cooldown_max', 'who' => 'unit', 'at' => 'after_combat' } }],
        [/\Aunit receives consecutive attacks(?: and foe uses (?:an? )?(?<weapons>[a-z ,]+))?\z/,
         ->(m) { { 'type' => 'consecutive_attacks', 'weapons' => m[:weapons] && list(m[:weapons]) }.compact },],
        [/\A#{WHO} can (?:perform|make) a follow-up attack\z/o, ->(m) { { 'type' => 'can_follow_up', 'who' => m[:who] } }],
        [/\Aunit initiates combat after an ally has already acted\z/, ->(_) { { 'type' => 'initiates_after_ally_acted' } }],
        [/\Aattacking in Aether Raids\z/, ->(_) { { 'type' => 'aether_raids_attack' } }],
        [/\A#{WHO} attacked\z/o, ->(m) { { 'type' => 'attacked', 'who' => m[:who] } }],
        [/\A#{WHO} deals damage to (?:foe|unit)(?: during combat)?\z/o, lambda { |m|
          { 'type' => 'deals_damage', 'who' => m[:who] }
        },],
        [/\A(?:(?<who>unit|foe)'s )?Special triggers\z/, lambda { |m|
          { 'type' => 'special_triggers', 'who' => m[:who] || 'unit' }
        },],
        [/\A(?:(?<who>unit|foe)'s )?Special (?:is )?triggered\z/, lambda { |m|
          { 'type' => 'special_triggered', 'who' => m[:who] || 'unit' }
        },],
        [/\ACanto triggers\z/, ->(_) { { 'type' => 'canto_triggers' } }],
        [/\ASing or Dance is used\z/, ->(_) { { 'type' => 'refresh_used' } }],
        [/\Adefending in Aether Raids\z/, ->(_) { { 'type' => 'aether_raids_defense' } }],
        [/\Ahealing an ally with a staff\z/, ->(_) { { 'type' => 'staff_heal' } }],
        [/\A(?<var>[XYZ]) (?<op>≥|≤|=|>|<) (?<value>\d+)\z/, lambda { |m|
          { 'type' => 'variable', 'var' => m[:var], 'op' => m[:op], 'value' => m[:value].to_i }
        },],
        [/\A(?:(?<who>unit)'s )?Special cooldown count is at its maximum value(?: - (?<minus>\d))?\z/,
         ->(m) { { 'type' => 'special_cooldown_max', 'who' => m[:who] || 'unit', 'minus' => m[:minus]&.to_i }.compact },],
        [/\Aunit is not adjacent to an ally with an active ?(?<status>#{KEYWORD}) ?effect\z/o,
         ->(m) { { 'type' => 'near_ally', 'who' => 'unit', 'within' => 1, 'status' => Vocabulary.keyword(m[:status]), 'negated' => true } },],
        [/\Aunit or foe is engaged\z/, ->(_) { { 'any' => %w[unit foe].map { |who| { 'type' => 'engaged', 'who' => who } } } }],
        [/\A#{WHO}'s attack can trigger (?:unit|foe)'s Special\z/o, lambda { |m|
          { 'type' => 'can_trigger_special', 'who' => m[:who] }
        },],
        [/\A#{WHO}'s attack triggers (?:unit|foe)'s Special\z/o, lambda { |m|
          { 'type' => 'special_triggers', 'who' => m[:who] }
        },],
        [/\A#{WHO}'s Special is ready\z/o, ->(m) { { 'type' => 'special_ready', 'who' => m[:who] } }],
        [/\Adecreasing the Spd difference necessary to make a follow-up attack by (?<n>\d+) would allow unit to trigger a follow-up attack(?: \(excluding guaranteed or prevented follow-ups\))?\z/,
         ->(m) { { 'type' => 'potent_check', 'who' => 'unit', 'spd' => m[:n].to_i } },],
        [/\Aa (?<kinds>Rally|movement|Rally or movement) Assist skill(?: \([^)]*\))? is used by unit(?<or> or targets unit)?\z/,
         ->(m) { { 'type' => 'assist_used', 'kinds' => m[:kinds].split(' or '), 'targets_unit' => !m[:or].nil? } },],
      ].freeze

      # `unit's HP ≥ 70% when Special triggers`
      SPECIAL_TRIGGERS = / when Special triggers\z/
      DURING_COMBAT = /(?<! or) during combat\z/

      module_function

      # A condition ending with `during combat` is checked with the in-combat values: `'at' => 'combat'`.
      def parse(text)
        text = text.strip
        in_combat = text.match?(DURING_COMBAT)
        text, notes = Text.strip_trailing_groups(text.sub(DURING_COMBAT, ''))
        moment = 'combat' if in_combat
        moment = 'special_triggers' if text.match?(SPECIAL_TRIGGERS)
        node = clauses(text.sub(SPECIAL_TRIGGERS, ''))
        node = { 'at' => moment }.merge(node) if moment && node['type'] != 'text'
        notes.any? ? node.merge('notes' => notes) : node
      end

      # `A or B, and also, if C or D`: both
      def clauses(text)
        nodes = text.split(', and also, if ').map { |part| parse_text(part) }
        return { 'all' => nodes } if nodes.size > 1 && nodes.none? { |node| node['type'] == 'text' }

        parse_text(text.gsub(', and also, if ', ' and if '))
      end

      def parse_text(text)
        atom(text) || nested(text) || both(text) || either(text) || join(text, ' or ', 'any') || join(text, ' and ', 'all') ||
          { 'type' => 'text', 'text' => text }
      end

      # `a Rally or movement Assist skill is used by unit, if there is no【Divine Vein (Ice)】...`: both
      def nested(text)
        return if text.match?(/ (?:or|and) if /)

        first, *others = Text.split_top_level(text, /, (?=if )/)
        return if others.empty?

        nodes = [first, *others].map { |part| parse_text(part.delete_prefix('if ')) }
        { 'all' => nodes } if nodes.none? { |node| node['type'] == 'text' }
      end

      # `unit initiates combat or foe's Range = 2, and if ...`: the `or` is inside the first part
      def both(text)
        parts = Text.split_top_level(text, /, and (?=if )/)
        return if parts.size < 2 || !text.include?(' or ') || text.include?(', or ')

        nodes = parts.map { |part| parse_text(part.delete_prefix('if ')) }
        { 'all' => nodes } if nodes.none? { |node| node['type'] == 'text' }
      end

      # `A and B, or if C and D`; `A, if B and C, or if D`: one of the parts
      def either(text)
        return unless text.include?(', or if ') && text.include?(' and ')

        parts = Text.split_top_level(text, /, (?:or )?(?=if )/)
        nodes = parts.map { |part| parse_text(part.delete_prefix('if ')) }
        { 'any' => nodes } if nodes.none? { |node| node['type'] == 'text' }
      end

      def atom(text)
        Members.retry(text, read_atom(text)) { |own| read_atom(own) }
      end

      def read_atom(text)
        GRAMMAR.each do |pattern, builder|
          match = pattern.match(text)
          node = match && builder.call(match)
          return node if node
        end
        nil
      end

      # Find the split of `text` on `word` where every part is a known condition.
      def join(text, word, key)
        list = /, (?=(?:unit|foe|if)\b|【)/ if word == ' or ' && text.include?(', or ')
        pieces = Text.split_top_level(text, Regexp.union(*[/,? #{word.strip}(?=[ 【])|, (?=if )/, list].compact))
        return if pieces.size < 2

        nodes = partition(pieces, word, nil)
        { key => nodes } if nodes && nodes.size > 1
      end

      # => [node, ...] for the first grouping of `pieces` into known conditions, or nil
      def partition(pieces, word, subject)
        return [] if pieces.empty?

        pieces.size.downto(1) do |count|
          part = pieces.first(count).join(" #{word.strip} ").sub(/\Aif ?/i, '').strip
          node = atom(part) || (subject && atom("#{subject} #{part}"))
          next unless node

          rest = partition(pieces.drop(count), word, part[SUBJECT] || subject)
          return [node, *rest] if rest
        end
        nil
      end

      def compare(type, match)
        node = { 'type' => type, 'who' => match[:who], 'op' => match[:op], 'value' => match[:value].to_i }
        node['at'] = 'start_of_combat' if match[:start]
        node
      end

      def stat_compare(match)
        node = { 'type' => 'stat_compare', 'who' => match[:who], 'stat' => Vocabulary.stats(match[:stat]).first,
                 'op' => match[:op], 'other' => match[:other].tr(' ', '_'), 'other_stat' => Vocabulary.stats(match[:stat2]).first, }
        node['plus'] = match[:plus].to_i * (match[:sign] == '-' ? -1 : 1) if match[:plus]
        node
      end

      def stat_sum_compare(match)
        sides = [match[:stats], match[:stats2]].map { |names| Vocabulary.stats(names.delete(' ').tr('+', '/')) }
        { 'type' => 'stat_sum_compare', 'who' => match[:who], 'stats' => sides.first, 'op' => match[:op],
          'other' => match[:other], 'other_stats' => sides.last,
          'plus' => match[:plus].to_i * (match[:sign] == '-' ? -1 : 1), }
      end

      # nil when the formula does not know what is counted
      def count_compare(what, operator, value)
        amount = Formula.parse("number of #{what}")
        amount && { 'type' => 'count_compare', 'expr' => "number of #{what}", 'formula' => amount, 'op' => operator, 'value' => value.to_i }
      end

      MOVES = %w[infantry armored cavalry flying].freeze
      WEAPONS = %w[beast dragon].freeze

      # `foe is beast, cavalry, or flying`; nil for another word
      def kinds(who, names)
        nodes = names.map do |name|
          next { 'type' => 'move', 'who' => who, 'move' => name } if MOVES.include?(name)

          { 'type' => 'weapon', 'who' => who, 'weapons' => [name] } if WEAPONS.include?(name)
        end
        { 'any' => nodes } if nodes.all?
      end

      # `sword, lance, or beast damage`: the weapon is `beast`
      def list(text)
        text.split(/, (?:or |and )?| or | and /).map { |name| name.strip.delete_suffix(' damage') }.reject(&:empty?)
      end
    end
  end
end
