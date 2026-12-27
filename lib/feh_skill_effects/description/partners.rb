# frozen_string_literal: true

module FehSkillEffects
  module Description
    # The support partner of unit (Ally Support), and the target ally chosen from it.
    #
    # `certain target ally` is defined by a note or by the next sentence: `If support partner is on player team, targets
    # any support partner; otherwise, targets ally with the highest Def at start of battle, excluding unit.`
    # => `{ 'who' => 'partner_or_ally', 'otherwise' => { 'highest' => ['def'], 'at' => 'start_of_battle' } }`
    module Partners
      PARTNER = "(?:(?:any|all) )?(?:unit's )?support partners?(?: \\(if any\\))?"
      THEIR = "(?:a |unit's |their )?support partner"
      STAT = '(?<stat>HP|Atk|Spd|Def|Res)'

      TARGETS = [
        [/\A(?:(?<include>unit) and )?#{PARTNER}(?: within (?<spaces>\d+) spaces(?: of unit)?)?\z/o,
         ->(m) { { 'who' => 'support_partner', 'include' => m[:include], 'within' => m[:spaces]&.to_i }.compact },],
        [/\Asupport partner or ally with the highest #{STAT} within (?<spaces>\d+) spaces of unit\z/o,
         ->(m) { { 'who' => 'partner_or_ally', 'within' => m[:spaces].to_i, 'otherwise' => highest(m[:stat], within: m[:spaces]) } },],
        # those with the same stat are all concerned
        [/\A(?<who>ally|allies) with (?:the )?highest #{STAT}(?: on player team)?(?<start> at start of battle)?(?:(?: among allies)? within (?<spaces>\d+) spaces of unit)?(?:, excluding unit,?)?\z/o,
         ->(m) { { 'who' => m[:who], **highest(m[:stat], at: m[:start] && 'start_of_battle', within: m[:spaces]) } },],
      ].freeze
      CONDITIONS = [
        [/\Aunit is within (?<spaces>\d+) spaces of #{THEIR}\z/o, ->(m) { { 'type' => 'near_support', 'within' => m[:spaces].to_i } }],
        [/\Aunit is (?<no>not )?on a team with (?:only 1 support partner|#{THEIR})\z/o, ->(m) { on_map(m[:no]) }],
        [/\Asupport partner is (?<no>not )?on the map\z/, ->(m) { on_map(m[:no]) }],
        [/\Athere is no support partner on the map\z/, ->(_) { on_map(true) }],
        [/\Athere is a support partner with Support Rank of S\+ on the map\z/, ->(_) { on_map(nil).merge('rank' => 'S+') }],
        [/\Aunit is (?:within (?<spaces>\d+) spaces of|on a team with) two allies in a support-partner pair\z/,
         ->(m) { { 'type' => 'near_support_pair', 'within' => m[:spaces]&.to_i }.compact },],
      ].freeze
      EFFECTS = [
        [/\Aunit can move to a space (?:adjacent to|within (?<n>\d+) spaces of) support partner(?<bonded> or allies with the ?【Bonded】 ?effect active)?\z/i,
         ->(m) { { 'type' => 'warp', 'within' => (m[:n] || 1).to_i, 'of' => 'support_partner', 'or_status' => m[:bonded] && 'Bonded' }.compact },],
        [/\Aunit can move to a space within (?<n>\d+) spaces of any support partner within (?<ally>\d+) spaces(?: of unit)?\z/i,
         ->(m) { { 'type' => 'warp', 'within' => m[:n].to_i, 'of' => 'support_partner', 'ally_within' => m[:ally].to_i } },],
      ].freeze

      OR_ALLY = /any support partner within (?<n>\d+) spaces of unit or, if unit is not on a team with unit's support partner, to (?=ally with the highest \w+ within \k<n> spaces of unit)/
      CHOICE = /if support partner(?<foot> other than cavalry with a Range = 2)? is on player team, (?:targets|target ally is) any support partner(?: within (?<near>\d+) spaces of unit)?; otherwise, (?:targets|target ally is) (?:(?<any>any ally)|(?:the )?ally with (?:the )?highest (?<max>max )?#{STAT}(?: on player team)?(?<start> at start of battle)?(?: within (?<spaces>\d+) spaces of unit)?)/io
      ONLY_ONE = /if number of allies that qualify ≥ 2, it's treated as though there is no target ally/
      CERTAIN = /\A(?:(?<include>unit) and )?(?:a )?certain target all(?:y|ies)(?: within (?<spaces>\d+) spaces of unit| within (?<rows>\d+) rows or (?<columns>\d+) columns centered on unit)?(?<cooldown> with Special cooldown count at its maximum value(?: - (?<minus>\d))?)?\z/

      module_function

      def normalize(text)
        text.gsub(OR_ALLY, 'support partner or ')
      end

      def on_map(negated)
        { 'type' => 'support_on_map', 'negated' => negated && true }.compact
      end

      def highest(stat, at: nil, within: nil)
        { 'highest' => Vocabulary.stats(stat), 'at' => at, 'within' => within&.to_i }.compact
      end

      # Replace `certain target ally`, once the notes are read: the choice is next to it, or the only one of the skill.
      def call(parsed)
        body = parsed['body']
        only = choices(body).then { |all| all.first if all.uniq.one? }
        body.each do |paragraph|
          own = choices(paragraph).uniq
          choice = own.one? ? own.first : (only if own.empty?)
          resolve(paragraph, choice) if choice
        end
      end

      def choices(node)
        found = []
        NoteData.each_node(node) do |child|
          next unless child.is_a?(Hash) && child['notes'].is_a?(Array)

          child['notes'].each { |note| found << choice(note.is_a?(String) ? note : note['text'].to_s) }
        end
        found.compact
      end

      def choice(text)
        match = CHOICE.match(text)
        return unless match

        { 'who' => 'partner_or_ally', 'within' => match[:near]&.to_i, 'otherwise' => otherwise(match, text),
          'without_ranged_cavalry' => match[:foot] && true, }.compact
      end

      # without a support partner
      def otherwise(match, text)
        ally = match[:any] ? {} : highest(match[:stat], at: match[:start] && 'start_of_battle', within: match[:spaces])
        ally['max_hp'] = true if match[:max]
        ally['only_one'] = true if text.match?(ONLY_ONE)
        ally
      end

      def resolve(paragraph, choice)
        NoteData.each_node(paragraph) do |node|
          next unless node.is_a?(Hash)

          %w[for target and_of].each do |key|
            target = node[key]
            match = target.is_a?(Hash) && target['who'] == 'text' && CERTAIN.match(target['text'])
            node[key] = target.except('who', 'text').merge(Marshal.load(Marshal.dump(choice)), area(match)) if match
          end
        end
      end

      def area(match)
        { 'include' => match[:include], 'within' => match[:spaces]&.to_i,
          'rows' => match[:rows]&.to_i, 'columns' => match[:columns]&.to_i,
          'cooldown_from_max' => match[:cooldown] && match[:minus].to_i, }.compact
      end
    end
  end
end
