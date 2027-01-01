# frozen_string_literal: true

module FehDataBuilder
  module Description
    # Duo and Harmonized Skills, which the player triggers: their sentences have no timing.
    #
    # `normalize` writes their own turns of phrase like those of the other skills: one effect and its target at a time.
    # `(May be used only if <condition>.)` => `{ 'usable_if' => <condition> }`, a sentence of its own.
    module Duo
      STATS = Vocabulary::STATS
      WHO = '(?:unit|foes|allies|closest foes|armored|infantry|cavalry|flying)\b[^.()":【]*?'
      # words which may hold a quoted effect, with its own periods
      ITEMS = '(?:"[^"]*"|[^."])+?'
      ENDING = '(?=\.(?:\s|\z))'
      SAME_TITLES = 'from the same titles as unit'

      # the one ally among those who can receive the effect; several with the same HP: nobody
      ONE = 'the one ally with the highest HP among allies'
      ONE_ALLY = /\A#{ONE}(?<titles> #{SAME_TITLES})?(?: or with the (?<status>[A-Z][^,]+?) effect)?(?: within (?<spaces>\d+) spaces of unit)?(?<acted> who have already acted)?(?<or_unit>, or unit without any)?\z/

      SQUARE = '(?<rows>\d+) rows and \k<rows> columns centered on unit'
      BAND = '(?<n>\d+) (?<axis>rows|columns) centered on unit'
      WEAPONS = '(?:bow|dagger|magic|staff|sword|lance|axe)'
      WEAPONS_OR_BEASTS = '(?:sword|lance|axe|bow|dagger|magic|staff|dragon|beast)'
      TARGETS = [
        [ONE_ALLY, ->(m) { one_ally(m) }],
        [/\A(?:(?<include>unit) and )?(?:(?<moves>#{TargetNames::MOVES}) )?(?<who>allies|foes) within #{SQUARE}\z/o,
         ->(m) { { 'who' => m[:who], **group(m), 'square' => m[:rows].to_i } },],
        [/\A(?:(?<include>unit) and )?(?:(?<moves>#{TargetNames::MOVES}) )?(?<who>allies|foes) within #{BAND}\z/o,
         ->(m) { { 'who' => m[:who], **group(m), m[:axis] => m[:n].to_i } },],
        [/\A(?:(?<include>unit) and )?(?<moves>#{TargetNames::MOVES}) (?<who>allies|foes) within (?<n>\d+) rows or \d+ columns centered on unit\z/o,
         ->(m) { { 'who' => m[:who], **group(m), 'rows' => m[:n].to_i, 'columns' => m[:n].to_i } },],
        [/\A(?<moves>#{TargetNames::MOVES}) (?<weapons>#{WEAPONS}(?:,? (?:and )?#{WEAPONS})*) (?<who>foes) within (?<n>\d+) rows or \d+ columns centered on unit\z/o,
         lambda { |m|
           { 'who' => m[:who], **group(m), 'weapons' => m[:weapons].scan(/#{WEAPONS}/o), 'rows' => m[:n].to_i, 'columns' => m[:n].to_i }
         },],
      ].freeze

      CONDITIONS = [
        [/\Aunit has already entered combat during the current turn\z/, ->(_) { { 'type' => 'entered_combat_this_turn', 'who' => 'unit' } }],
        [/\Aunit has not entered combat on the current turn\z/,
         ->(_) { { 'type' => 'entered_combat_this_turn', 'who' => 'unit', 'negated' => true } },],
        [/\Aunit has already acted and an ally within (?<n>\d+) spaces of unit has entered combat during the current turn\z/,
         lambda { |m|
           { 'all' => [{ 'type' => 'acted', 'who' => 'unit' },
                       { 'type' => 'near_ally', 'who' => 'unit', 'within' => m[:n].to_i, 'entered_combat' => true },] }
         },],
        [/\A(?:Duo|Harmonized) Skill has already been used\z/, ->(_) { { 'type' => 'duo_used' } }],
      ].freeze

      EFFECTS = [
        [/\Aneutralizes any ?【?Penalty】?(?: effects)? (?:active )?on (?<target>(?!unit\z|foe\z|target).+)\z/i,
         ->(m) { { 'type' => 'neutralize', 'what' => 'penalty_effects', 'target' => Targets.parse(m[:target]) } },],
        [/\Aneutralizes (?<n>any|two) ?【Bonus】 ?(?:effects )?(?<only>\(excluding stat bonuses\) )?(?:active )?on (?<target>(?:target and )?foes .+)\z/i,
         lambda { |m|
           { 'type' => 'neutralize', 'what' => 'bonus_effects', 'target' => Targets.parse(m[:target]),
             'count' => m[:n] == 'two' ? 2 : nil, 'statuses_only' => m[:only] && true, }.compact
         },],
        [/\Aneutralizes "effective against (?<a>[a-z]+)" bonuses and "effective against (?<b>[a-z]+)" bonuses\z/i,
         ->(m) { { 'type' => 'neutralize', 'what' => 'effective', 'against' => [m[:a], m[:b]] } },],
        [/\Are-enables Canto for (?<target>.+)\z/i, ->(m) { { 'type' => 're_enable_canto', 'target' => Targets.parse(m[:target]) } }],
        [/\Aunit can use (?:Duo|Harmonized) Skill again\z/, ->(_) { { 'type' => 'duo_reset' } }],
        [/\Aaction ends immediately\z/i, ->(_) { { 'type' => 'end_action', 'who' => 'unit' } }],
        [/\Amoves allies adjacent to unit to opposite side of unit\z/i, ->(_) { { 'type' => 'move_adjacent_allies_across' } }],
        [/\ADeals damage to (?<target>foes within \d+ spaces) = (?<n>\d+) \+ (?<percent>\d+)% of total damage dealt to HP of (?<allies>allies within \d+ spaces) \(max (?<max>\d+)\)\z/i,
         lambda { |m|
           lost = { 'percent' => m[:percent].to_i, 'term' => { 'total_damage_taken' => Targets.parse(m[:allies]) } }
           { 'type' => 'fixed_damage', 'target' => Targets.parse(m[:target]),
             'value' => { 'expr' => "#{m[:n]} + #{m[:percent]}% of total damage dealt to HP of #{m[:allies]}",
                          'max' => m[:max].to_i, 'formula' => { 'sum' => [m[:n].to_i, lost] }, }, }
         },],
        [/\Aany effect that can be triggered only once per turn by unit's equipped Special skill can be triggered again if that effect has already been triggered\z/i,
         ->(_) { { 'type' => 'reset_once_per_turn', 'of' => 'special' } },],
      ].freeze

      # the target of the last effect is also the one of those before it
      SHARED = [
        [/Neutralizes any ?【Penalty】 ?, restores (?<hp>\d+) HP, and grants ?(?<items>#{ITEMS}) for 1 turn to (?<to>#{WHO})#{ENDING}/o,
         'Neutralizes any【Penalty】on \k<to>. Restores \k<hp> HP to \k<to>. Grants \k<items> to \k<to> for 1 turn',],
        [/Neutralizes any ?【Penalty】 ?, restores (?<hp>\d+) HP, and grants ?(?<items>#{ITEMS}) ?to (?<to>#{WHO}) for 1 turn#{ENDING}/o,
         'Neutralizes any【Penalty】on \k<to>. Restores \k<hp> HP to \k<to>. Grants \k<items> to \k<to> for 1 turn',],
        [/Neutralizes any ?【Penalty】 ?and grants ?(?<items>#{ITEMS}) ?to (?<to>#{WHO}) for 1 turn#{ENDING}/o,
         'Neutralizes any【Penalty】on \k<to>. Grants \k<items> to \k<to> for 1 turn',],
        [/Neutralizes two ?【Bonus】 ?effects, excluding stat bonuses and inflicts ?(?<items>#{ITEMS}) ?on (?<to>#{WHO})(?= \(|\.)/o,
         'Neutralizes two【Bonus】effects (excluding stat bonuses) on \k<to>. Inflicts \k<items> on \k<to>',],
        [/Grants ?(?<items>【#{ITEMS}) and restores (?<hp>\d+) HP to (?<to>#{WHO})#{ENDING}/o,
         'Grants \k<items> to \k<to>. Restores \k<hp> HP to \k<to>',],
        [/Grants Special cooldown count-(?<n>\d) and (?<items>【[^】]+】) ?to (?<to>#{WHO})#{ENDING}/o,
         'Grants Special cooldown count-\k<n> to \k<to>. Grants \k<items> to \k<to>',],
        [/Inflicts ?(?<items>【#{ITEMS}), and Special cooldown count\+(?<n>\d) on (?<to>#{WHO})#{ENDING}/o,
         'Inflicts \k<items> on \k<to>. Inflicts Special cooldown count+\k<n> on \k<to>',],
        [/(?<=】| )on (?<a>foes in cardinal directions of unit) and ?(?<item>【[^】]+】) ?on (?=foes within)/,
         'on \k<a> and inflicts \k<item> on ',],
      ].freeze

      ACTION = 'Grants another action to'
      ACTED = /who have already acted, targets ally with the highest HP among those allies; otherwise, targets unit/
      OTHERS = /; if multiple targets meet the conditions, effect will not trigger/
      CERTAIN = /Grants another action to (?:a )?certain target, and if Canto has already been triggered, re-enables Canto/
      LAWS = "allies #{SAME_TITLES} or allies with the (?<status>[A-Z][^,]+?) effect active on the map".freeze
      WORDINGS = [
        ['(max damage: ', '(max '],
        ['Grants unit another action', "#{ACTION} unit"],
        [/#{CERTAIN} \(if there are allies (?:(?<titles>#{SAME_TITLES}) on the map|(?<near>within \d+ spaces of unit)) #{ACTED}#{OTHERS}\)/o,
         ->(m) { action_and_canto("#{ONE} #{m[:titles] || m[:near]} who have already acted, or unit without any") },],
        [/#{CERTAIN} \(if there are #{LAWS}, targets ally with the highest HP among those allies who have already acted#{OTHERS}\)/o,
         ->(m) { action_and_canto("#{ONE} #{SAME_TITLES} or with the #{m[:status]} effect who have already acted") },],
        [/#{ACTION} ally with the highest HP that is (?<near>within \d+ spaces)(?: of unit)?,? (?:and )?has already acted(?<titles>, and is #{SAME_TITLES})? \(excluding unit\)/o,
         ->(m) { "#{ACTION} #{ONE}#{" #{SAME_TITLES}" if m[:titles]} #{m[:near]} of unit who have already acted" },],
        [/If there is only one ally with the highest HP among allies (?<near>within \d+ spaces of unit) who have already acted, grants another action to ally, re-enables Canto if Canto has already been triggered, and grants ?(?<items>.+?) ?to that ally for 1 turn/,
         lambda { |m|
           one = "#{ONE} #{m[:near]} who have already acted"
           "#{action_and_canto(one)}. Grants #{m[:items]} to #{one} for 1 turn"
         },],
        # the Japanese text says 行動済みの味方, and so does the game: an ally who has yet to act is never the target
        [/Grants another action, (?<stats>#{STATS}\+\d+), and the (?<status>"[^"]+") status to adjacent ally with the highest HP for 1 turn/o,
         lambda { |m|
           one = "#{ONE} within 1 spaces of unit who have already acted"
           "#{ACTION} #{one}. Grants #{m[:stats]} and #{m[:status]} to #{one} for 1 turn"
         },],
        [/unit, (?<allies>allies #{SAME_TITLES}), and allies with the (?<status>[A-Z][^,.]+?) effect active/o,
         ->(m) { "unit and #{m[:allies]} or with the #{m[:status]} effect" },],
        [/If any foes are in cardinal directions of unit or ?【Penalty】 ?is active on any foes, inflicts ?(?<items>.+?) ?on those foes/,
         lambda { |m|
           ['in cardinal directions of unit', 'on the map with the 【Penalty】 effect active']
             .map { |where| "Inflicts #{m[:items]} on foes #{where} through their next actions" }.join('. ')
         },],
        [/If unit or any (?<near>ally within \d+ spaces) has their Special cooldown count at its maximum value, grants them/,
         ->(m) { "For unit and #{m[:near].sub('ally', 'allies')}, if Special cooldown count is at its maximum value, grants" },],
        [/(?<=\A|\. )(?<moves>[A-Z][a-z]+ and [a-z]+ allies within \d+ spaces) of unit \(including unit\)(?= can move)/,
         ->(m) { "Unit and #{m[:moves].downcase}" },],
        [/(?<stats>#{STATS}\+\d+) to (?<to>#{WHO}), and they can move 1 extra space\. \(That turn only\. Does not stack\.\)/o,
         ->(m) { "#{m[:stats]} and \"unit can move 1 extra space\" to #{m[:to]} for 1 turn." },],
        [/(?<=centered on unit)\. \(That turn only\. Does not stack\.\)/, ->(_) { ' for 1 turn.' }],
        [/on (?<weapons>[a-z, ]+) foes (?<area>within[^.]+?) if they are also (?<moves>infantry, armored, or cavalry) foes/,
         ->(m) { "on #{m[:moves].sub(' or', ' and')} #{m[:weapons]} foes #{m[:area]}" },],
      ].freeze

      # a list ends with its sentence, or with a quote which has its own period
      LISTED = '(?:"[^"]*[^".]"|\([^)]*\)|[^."])*'
      FOLLOWING = /
        (?<verb>[Gg]rants|[Ii]nflicts)\ ?(?<first>(?:【[^】]*】|[^.:"【])+?\ ?and\ )?
        the\ following(?:\ status|\ effect)?(?:es|s)?\ (?<to>(?:to|on)\ [^.:"]+?):\s+(?<list>#{LISTED}(?:"[^"]*\."|(?=\.(?:\s|\z))\.))
      /ox
      USABLE = /\(May be used only if (?<condition>[^()]+)\.\)/
      USABLE_IF = /\AMay be used only if (?<condition>.+)\z/

      module_function

      def normalize(text)
        text = text.gsub(FOLLOWING) { following(::Regexp.last_match) }
        text = WORDINGS.reduce(text) do |result, (from, to)|
          to.is_a?(String) ? result.gsub(from, to) : result.gsub(from) { to.call(::Regexp.last_match) }
        end
        SHARED.reduce(text) { |result, (from, to)| result.gsub(from, to) }.gsub(USABLE, 'May be used only if \k<condition>.')
      end

      # `Grants the following effects to unit for 1 turn: "A," and "B."` => `Grants "A" and "B" to unit for 1 turn.`
      def following(match)
        list = match[:list].strip.delete_suffix('.')
        return match[0] unless match[:to].match?(/ (?:for 1 turn|through their next actions)\z/)

        list, notes = Text.strip_trailing_groups(list)
        list = "\"#{list}\"" if list.match?(/\A[a-z]/)
        list = list.gsub(/"([^"]*?)[.,]?"/, '"\1"')
        "#{match[:verb]} #{match[:first]}#{list} #{match[:to]}#{notes.map { |note| " (#{note})" }.join}."
      end

      def action_and_canto(target)
        "#{ACTION} #{target}. Re-enables Canto for #{target}"
      end

      # => a node, or nil
      def sentence(body)
        match = USABLE_IF.match(body)
        { 'usable_if' => Conditions.parse(match[:condition]) } if match
      end

      def one_ally(match)
        { 'who' => 'ally', 'highest' => ['hp'], 'only_one' => true, 'same_title' => match[:titles] && true,
          'or_status' => match[:status], 'within' => match[:spaces]&.to_i, 'acted' => match[:acted] && true,
          'or_unit' => match[:or_unit] && true, }.compact
      end

      def group(match)
        names = match.names
        { 'include' => names.include?('include') ? match[:include] : nil, 'move' => TargetNames.move_types(match[:moves]) }.compact
      end
    end
  end
end
