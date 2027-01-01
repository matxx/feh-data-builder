# frozen_string_literal: true

module FehDataBuilder
  module Description
    # Who an effect applies to: `unit`, `foe`, `allies within 2 spaces of unit`...
    #
    # => { 'who' => 'unit' | 'foe' | 'target' | 'allies' | 'foes' | ..., 'within' => 2, ... }
    module Targets
      AREA = '(?:within (?<spaces>\d+) spaces? of (?<of>unit|foe|target|that foe|target ally)|' \
             'within (?<rows>\d+) rows or (?<columns>\d+) columns centered on (?<of>unit|foe|target)|' \
             '(?<adjacent>adjacent to (?<of>unit|foe|target)))'

      GRAMMAR = [
        *Synonyms::TARGET_GRAMMAR,
        *Equivalents::TARGET_GRAMMAR,
        *Paraphrases::TARGET_GRAMMAR,
        *Expressions::TARGET_GRAMMAR,
        *Idioms::TARGET_GRAMMAR,
        *Restatements::TARGET_GRAMMAR,
        *Rewordings::TARGET_GRAMMAR,
        *Variants::TARGET_GRAMMAR,
        *Uniques::TARGETS,
        *OnMap::TARGETS,
        *Raids::TARGETS, *Remainders::TARGETS, *Refines::TARGETS,
        *Partners::TARGETS,
        *Styles::TARGETS,
        *Duo::TARGETS,
        *Cadenza::TARGETS,
        [/\A(?:(?<include>unit) and )?(?<weapons>#{Duo::WEAPONS_OR_BEASTS}(?:,? (?:or )?#{Duo::WEAPONS_OR_BEASTS})*) allies within (?<n>\d+) spaces of unit\z/o,
         lambda { |m|
           { 'who' => 'allies', 'include' => m[:include], 'within' => m[:n].to_i,
             'weapons' => m[:weapons].scan(/#{Duo::WEAPONS_OR_BEASTS}/o), }.compact
         },],
        [/\A(?<include>unit|foe|target) and (?<who>allies|foes) #{AREA}\z/o, :area],
        [/\A(?<who>allies|foes|ally|foe) #{AREA}\z/o, :area],
        [/\A(?<who>foes) that are within (?<spaces>\d+) spaces of another foe\z/, lambda { |m|
          area(m).merge('of' => 'another_foe')
        },],
        [/\A(?:(?<include>unit) and )?(?<who>allies|foes) within (?<spaces>\d+) spaces\z/, :area],
        [/\A(?<who>adjacent) (?<group>allies|foes)\z/, :adjacent],
        [/\A(?<include>unit) and allies from the same titles as unit(?: or with the (?<status>[A-Z][^,]+?) effect)?\z/,
         ->(m) { { 'who' => 'allies', 'include' => 'unit', 'same_title' => true, 'or_status' => m[:status] }.compact },],
        [/\A(?<who>allies|foes) within (?<rows>\d+) (?:rows or \d+ columns|columns or \d+ rows) centered on unit\z/,
         ->(m) { { 'who' => m[:who], 'rows' => m[:rows].to_i, 'columns' => m[:rows].to_i } },],
        [/\A(?<who>target|target ally) and (?<group>allies|foes) within (?<spaces>\d+) spaces? of target\z/,
         ->(m) { { 'who' => m[:group], 'include' => 'target', 'within' => m[:spaces].to_i, 'of' => 'target' } },],
        [/\A(?:(?<include>unit) and )?Pair Up cohort\z/, ->(m) { { 'who' => 'pair_up_cohort', 'include' => m[:include] }.compact }],
        [/\A(?<who>ally|foe)(?: on the enemy team)? with the highest (?<stats>(?:HP|Atk|Spd|Def|Res)(?:\+(?:Atk|Spd|Def|Res))*)(?: total)?\z/,
         ->(m) { { 'who' => m[:who].sub('foe', 'foes'), 'highest' => m[:stats].split('+').map { |stat| Vocabulary::STAT_NAMES.fetch(stat) } } },],
        [/\Afoes that trigger Canto in this space\z/, ->(_) { { 'who' => 'foes', 'canto_here' => true } }],
        [/\A(?<who>allies|foes) in cardinal directions of unit\z/, ->(m) { { 'who' => m[:who], 'cardinal' => true } }],
        [/\A(?<who>foes) in cardinal directions with (?<stat>Atk|Spd|Def|Res) (?<op>[<>≤≥]) unit's (?:Atk|Spd|Def|Res)\z/,
         ->(m) { { 'who' => m[:who], 'cardinal' => true, 'filter' => { 'stat' => Vocabulary.stats(m[:stat]).first, 'op' => m[:op] } } },],
        [/\Anearest foes within (?<spaces>\d+) spaces(?: of (?<of>unit))?\z/,
         ->(m) { { 'who' => 'nearest_foes', 'within' => m[:spaces].to_i, 'of' => m[:of] }.compact.reject { |_, v| v == 'unit' } },],
        [/\A(?<include>unit) and adjacent (?<who>allies)\z/, :adjacent],
        [/\A(?:closest|nearest) foes(?: within (?<within>\d+) spaces of unit)? and (?:any )?foes? within (?<spaces>\d+) spaces of those foes\z/,
         ->(m) { { 'who' => 'nearest_foes', 'within' => m[:within]&.to_i, 'splash' => m[:spaces].to_i }.compact },],
        [/\Afoes in cardinal directions of unit and target\z/, ->(_) { { 'who' => 'foes', 'cardinal' => true, 'of' => 'unit_and_target' } }],
        [/\Afoes with (?<stat>Atk|Spd|Def|Res) (?<op>[<>≤≥]) unit's (?:Atk|Spd|Def|Res) (?:and )?that are within (?<spaces>\d+) spaces of another foe\z/,
         lambda { |m|
           { 'who' => 'foes', 'within' => m[:spaces].to_i, 'of' => 'another_foe',
             'filter' => { 'stat' => Vocabulary.stats(m[:stat]).first, 'op' => m[:op] }, }
         },],
        [/\Afoes adjacent to another foe\z/, ->(_) { { 'who' => 'foes', 'within' => 1, 'of' => 'another_foe' } }],
        [/\Afoes in cardinal directions of unit and target with Range = (?<range>\d)\z/,
         ->(m) { { 'who' => 'foes', 'cardinal' => true, 'of' => 'unit_and_target', 'range' => m[:range].to_i } },],
        [/\A(?:(?<include>unit) and )?(?<who>allies|foes)(?: on the map)? with (?:the ?)?(?<status>#{Vocabulary::KEYWORD}) ?(?:effect active(?: on the map)?|effect|active)\z/o,
         ->(m) { { 'who' => m[:who], 'include' => m[:include], 'map' => true, 'status' => Vocabulary.keyword(m[:status]) }.compact },],
        [/\A(?:(?<include>unit) and )?(?<who>allies) on the map with (?:the ?)?(?<a>#{Vocabulary::KEYWORD}) ?or ?(?<b>#{Vocabulary::KEYWORD}) ?effects active\z/o,
         lambda { |m|
           { 'who' => m[:who], 'include' => m[:include], 'map' => true, 'status' => [m[:a], m[:b]].map { |name| Vocabulary.keyword(name) } }.compact
         },],
        [/\Aallies who have already acted at least once on the current turn\z/,
         ->(_) { { 'who' => 'allies', 'map' => true, 'acted_this_turn' => true } },],
        [/\A(?:(?<include>unit) and )?(?<who>allies) closest to foes\z/,
         ->(m) { { 'who' => m[:who], 'include' => m[:include], 'closest_to_foes' => true }.compact },],
        [/\Aall infantry allies on team with HP < unit's HP\z/,
         ->(_) { { 'who' => 'allies', 'map' => true, 'move' => 'infantry', 'filter' => { 'stat' => 'hp', 'op' => '<' } } },],
        [/\A(?<who>allies|foes) with (?:the )?(?<status>.+?) effect within (?<spaces>\d+) spaces of unit(?:, excluding unit)?\z/,
         ->(m) { { 'who' => m[:who], 'within' => m[:spaces].to_i, 'status' => m[:status].delete('【】') } },],
        [/\A(?<who>allies|foes) on the map with (?:the )?(?<status>[^,]+?)(?: effect)? active\z/,
         ->(m) { { 'who' => m[:who], 'map' => true, 'status' => m[:status].delete('【】').strip } },],
        [/\A(?<move>infantry|armored|cavalry|flying) (?<who>allies|foes) within (?<spaces>\d+) spaces(?: of unit)?\z/,
         ->(m) { { 'who' => m[:who], 'within' => m[:spaces].to_i, 'move' => m[:move] } },],
        # several move types, or some with the unit
        [/\A(?:(?<include>unit) and )?(?<adjacent>adjacent )?(?<moves>#{TargetNames::MOVES}) (?<who>allies|foes)(?: within (?<spaces>\d+) spaces(?: of unit)?)?\z/o,
         ->(m) { moves(m) if m[:adjacent] || m[:spaces] },],
        # Pair Up is another unit, which these skills only name when it is there
        [/\Aunit and (?:unit's )?Pair Up cohort(?: \(if any\))?\z/, ->(_) { { 'who' => 'pair_up_cohort', 'include' => 'unit' } }],
        [/\A(?<who>allies|foes) on (?:the )?map with HP (?<op>[<>≤≥]) (?<value>\d+)%\z/,
         ->(m) { { 'who' => m[:who], 'map' => true, 'hp' => { 'op' => m[:op], 'value' => m[:value].to_i } } },],
        [/\A(?<include>unit) and (?<who>allies) on the map\z/, ->(m) { { 'who' => m[:who], 'include' => 'unit', 'map' => true } }],
        [/\A(?<who>allies|foes) on the map\z/, ->(m) { { 'who' => m[:who], 'map' => true } }],
        [/\A(?<who>allies|foes) within (?<n>\d+) spaces of unit with (?<stat>Atk|Spd|Def|Res) (?<op>[<>≤≥]) unit's (?:Atk|Spd|Def|Res)\+(?<plus>\d+)\z/,
         lambda { |m|
           { 'who' => m[:who], 'within' => m[:n].to_i, 'filter' => { 'stat' => Vocabulary.stats(m[:stat]).first, 'op' => m[:op], 'plus' => m[:plus].to_i } }
         },],
        # in the area, or anywhere with this status or these HP
        [/\Aunit and allies within (?:(?<n>\d+) spaces of unit|(?<rows>\d+) rows or \d+ columns centered on unit) or with (?:the (?<status>#{Vocabulary::KEYWORD}) effect active|HP ≥ (?<hp>\d+)%)\z/o,
         lambda { |m|
           { 'who' => 'allies', 'include' => 'unit', 'within' => m[:n]&.to_i, 'rows' => m[:rows]&.to_i, 'columns' => m[:rows]&.to_i,
             'or' => m[:status] ? { 'status' => Vocabulary.keyword(m[:status]) } : { 'hp' => { 'op' => '≥', 'value' => m[:hp].to_i } }, }.compact
         },],
        [/\Aallies with the (?<status>#{Vocabulary::KEYWORD}) effect active but without the (?<without>#{Vocabulary::KEYWORD}) effect active on the map\z/o,
         ->(m) { { 'who' => 'allies', 'map' => true, 'status' => Vocabulary.keyword(m[:status]), 'without' => Vocabulary.keyword(m[:without]) } },],
        [/\Afoes within range of unit's Special\z/, ->(_) { { 'who' => 'foes', 'special_area' => true } }],
        [/\A(?<who>foes) within (?<n>\d+) spaces of target with (?<status>#{Vocabulary::KEYWORD}) active\z/o,
         ->(m) { { 'who' => m[:who], 'within' => m[:n].to_i, 'of' => 'target', 'status' => Vocabulary.keyword(m[:status]) } },],
        [/\A(?<who>allies|foes) on the map (?:whose|with) (?<stat>Atk|Spd|Def|Res) (?<op>[<>≤≥]) unit's (?:Atk|Spd|Def|Res)(?: at start of combat)?\z/,
         ->(m) { { 'who' => m[:who], 'map' => true, 'filter' => { 'stat' => Vocabulary.stats(m[:stat]).first, 'op' => m[:op] } } },],
      ].freeze

      module_function

      def parse(text)
        text = text.strip.sub(/\s*;\z/, '').sub(/ (for 1 turn|through their next actions) after movement\z/, ' after movement \1')
        if (scope = /\A(?<target>.+?) after their combat\z/.match(text))
          return parse(scope[:target]).merge('scope' => 'after_their_combat')
        end
        if (condition = /\A(?<target>.+?) (?:when|if) (?<when>.+)\z/.match(text))
          return parse(condition[:target]).merge('when' => Conditions.parse(condition[:when]))
        end
        if (scope = Description::SCOPE.match(text))
          return parse(scope.pre_match).merge('scope' => Description::SCOPES.fetch(scope[:scope]))
        end
        return { 'who' => TargetNames::ALL[text] } if TargetNames::ALL.key?(text)

        GRAMMAR.each do |pattern, builder|
          match = pattern.match(text)
          target = match && (builder.is_a?(Symbol) ? send(builder, match) : builder.call(match))
          return target if target
        end
        Pairs.parse(text) || { 'who' => 'text', 'text' => text }
      end

      def area(match)
        target = { 'who' => plural(match[:who]) }
        target['include'] = match[:include] if match.names.include?('include') && match[:include]
        if match[:spaces]
          target['within'] = match[:spaces].to_i
        elsif match[:rows]
          target['rows'] = match[:rows].to_i
          target['columns'] = match[:columns].to_i
        else
          target['within'] = 1
        end
        of = match.names.include?('of') && match[:of]
        # `foe and foes within 3 spaces of that foe`
        of = 'foe' if of == 'that foe' && target['include'] == 'foe'
        target['of'] = of if of && of != 'unit'
        target
      end

      def moves(match)
        { 'who' => match[:who], 'include' => match[:include], 'within' => match[:adjacent] ? 1 : match[:spaces].to_i,
          'move' => TargetNames.move_types(match[:moves]), }.compact
      end

      def adjacent(match)
        target = { 'who' => match.names.include?('group') ? match[:group] : match[:who], 'within' => 1 }
        target['include'] = match[:include] if match.names.include?('include')
        target
      end

      def plural(who)
        { 'ally' => 'allies', 'foe' => 'foes' }.fetch(who, who)
      end
    end
  end
end
