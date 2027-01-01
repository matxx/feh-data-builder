# frozen_string_literal: true

module FehDataBuilder
  module Description
    # The captain skills of Summoner Duels, written like a skill which the captain has: `unit` is the captain.
    #
    # Their texts speak to the player: `all allies` is the whole team, captain included, as in the Japanese texts.
    # What only exists in Summoner Duels (the Capture Area, who attacks first) has no typed effect: it stays as text.
    module Captains
      AROUND = 'unit and allies within 2 spaces of unit'
      GIVEN = /(?<to>unit and allies within \d spaces of unit)/i
      NO_STACK = '(only highest value applied; does not stack)'
      PENALTIES = 'highest total penalties among target and foes within 2 spaces of target'

      WORDINGS = [
        [/\b[Yy]our captain\b/, 'unit'],
        [/\bCaptain\b/, 'Unit'],
        [/\bcaptain\b/, 'unit'],
        [/At (?:the )?start of turns (?<first>\d)(?:-| through )(?<last>\d), /, 'At the start of turns \k<first> through \k<last>, '],

        # --- what is given to the units around the captain
        [/#{GIVEN} receive: "If Spd > foe's Spd, /, '\k<to> gain: "If unit\'s Spd > foe\'s Spd during combat, '],
        [/Grants the following to #{GIVEN} during combat: "(?<effect>[^"]+?)\.?"/,
         ->(m) { "For #{m[:to]}, #{m[:effect].tr("'", '"')} during combat." },],
        [/Grants the following effect to #{GIVEN}: "(?<effect>[^"]+)"/, ->(m) { "#{first_up(m[:to])} gain: \"#{first_up(m[:effect])}\"" }],
        [/#{GIVEN} make guaranteed follow-up attacks\./, '\k<to> gain: "Unit makes a guaranteed follow-up attack during combat."'],
        [/For #{GIVEN}, grants (?<stats>\S+) and disables their skills and their foe's skills that (?<change>change attack priority) during combat\./,
         ->(m) { "#{first_up(m[:to])} gain: \"Grants #{m[:stats]} to unit and disables unit's and foe's skills that #{m[:change]} during combat.\"" },],
        [/Grants (?<stats>\S+) and neutralizes penalties to allies within 2 spaces of unit during combat\./,
         'Allies within 2 spaces of unit gain: "Grants \k<stats> to unit and neutralizes penalties on unit during combat."',],
        [/if any foe is adjacent to another foe, inflicts (?<stats>\S+) on that foe through its next action/,
         'inflicts \k<stats> on foes adjacent to another foe through their next actions',],
        [/inflicts (?<stats>\S+)-X on foe during combat \(X = (?<bonus>current bonus on each of foe's stats) × 2; (?<note>[^)]+)\)/i,
         "Inflicts penalty on foe's \\k<stats> during combat = \\k<bonus> × 2 (\\k<note>)",],
        [/grants Special cooldown charge \+1 per attack to #{GIVEN} for 1 turn and (?=inflicts)/,
         "grants \"Special cooldown charge +1 per attack during combat #{NO_STACK}\" to \\k<to> for 1 turn. At the start of turns 2 through 5, ",],
        [/Unit deals damage = X during combat and allies within (?<n>\d) spaces of unit deal damage = (?<part>\d+%) of X during combat \(X = [^;]+; (?<note>[^)]+)\)\./,
         "Unit deals +X damage during combat (X = #{PENALTIES}; \\k<note>). Allies within \\k<n> spaces of unit gain: " \
         "\"Unit deals +X damage during combat (X = \\k<part> of #{PENALTIES}; \\k<note>).\"",],

        # --- the whole team
        [/(?<=count-1 to )all allies\b/, 'unit and all allies'],
        [/When a foe's Savior effect triggers, inflicts (?<stats>\S+) on that foe during combat and that foe cannot counterattack\./,
         'Unit and all allies gain: "If foe triggers Savior, inflicts \k<stats> on foe and foe cannot counterattack during combat."',],

        # --- the other effects
        [/During unit's combat, (?=disables skills)/, 'During combat, '],
        [/Neutralizes bonuses of unit's foes during combat/, "Neutralizes foe's bonuses during combat"],
        [/Unit has 【Pathfinder】 effect\./, 'Effect:【Pathfinder】'],
        [/At the start of the turn, (?=unit can move 1 extra space)/, 'At start of turn, '],
        [/(?<=follow-up attack by 30 would allow unit to trigger a follow-up attack), triggers (?<potent>Potent Follow X%)/, ', triggers 【\k<potent>】'],
        [/during combat = number of Bonus effects active on target × 3, excluding stat bonuses/,
         'during combat = number of Bonus effects active on foe, excluding stat bonuses, × 3',],
        [/If unit uses or is targeted by a Rally or movement Assist skill, inflicts Gravity \(Movement = 1 space\) on foes with Range = 2 in cardinal directions of unit and target ally or unit and targeting ally after movement \(once per turn; [^)]+\)/,
         'If a Rally or movement Assist skill is used by unit or targets unit, inflicts 【Gravity】 on foes in cardinal ' \
         'directions of unit and target with Range = 2 (once per turn)',],
        [/if unit is within (?<n>\d) spaces of a foe, inflicts (?<what>Spd-7 and 【Frozen】) on closest foes to unit and foes within 2 spaces of those foes/,
         'inflicts \k<what> on closest foes within \k<n> spaces of unit and foes within 2 spaces of those foes through their next actions',],
      ].freeze

      # the keywords these texts write without their brackets, and their definitions
      KEYWORDS = [
        [/^(?<name>Dosage|Bulwark):$/, '【\k<name>】'],
        [/Assign Decoy to\ncaptain for 1 turn\. \((?<definition>[^)]+)\)/, "【Assign Decoy】 to captain for 1 turn.\n\n【Assign Decoy】\n\\k<definition>"],
      ].freeze

      module_function

      # The definitions of the keywords are those of the other skills: only what comes before them changes.
      def normalize(text)
        text = Phrasings.rewrite(Text.normalize(text), KEYWORDS)
        body, glossary = text.split(/\n\n(?=【)/, 2)
        body = body.split(/\n{2,}/).map { |paragraph| Phrasings.rewrite(Text.unwrap(paragraph), WORDINGS) }
        [*body.map { |paragraph| paragraph.gsub(/(?<=\A|\. )[a-z]/, &:upcase) }, *glossary].join("\n\n")
      end

      def first_up(text) = text.sub(/\A./, &:upcase)
    end
  end
end
