# frozen_string_literal: true

module FehSkillEffects
  module Description
    # Turns of phrase found in a few skills, written like those of the others before the grammars read them.
    module Phrasings
      STATS = Vocabulary::STATS
      KEYWORD = Vocabulary::KEYWORD
      BOTH = "unit's or ally's"
      OWN_STATS = %w[Atk Spd Def Res].freeze
      NEXT_ACTIONS = 'through their next actions'
      # `(...)`, possibly with parentheses inside
      NOTE = '\((?:[^()]|\([^()]*\))*\)'

      # --- lists and punctuation
      LISTS = [
        # the comma of a list inside the quotes: `"A," "B," and【C】`
        [/,"(?= (?:"|and|foe suffers))/, '",'],
        [/(?<=】),and (?=")/, ', and '],
        [/Enables (?<a>#{KEYWORD}) and (?=【Canto)/o, 'Enables \k<a>. Enables '],
        [/(?<=attack), during combat/, ' during combat'],
        [/neutralizes effects that grant "Special cooldown charge \+X", foe suffers/i,
         'neutralizes effects that grant "Special cooldown charge +X" to foe, foe suffers',],
        [/\bSpecial cooldown(?=\+Y on foe)/, 'Special cooldown count'],
        [/(?<=Special cooldown count) (?<sign>[+-]) (?=[XYZ] )/, '\k<sign>'],
      ].freeze

      # --- moments and conditions
      CONDITIONS = [
        [/After combat initiated by unit, (?=inflicts|grants)/, 'After combat, if unit initiated combat, '],
        [/(?<=\A|\. )On (?=turns? \d[^,.]*, (?:or )?if )/, 'If it is '],
        [/(?<on>active on (?:unit|foe)) (?<than>[≥≤] \d+), (?<without>excluding stat (?:bonuses|penalties))/, '\k<on>, \k<without>, \k<than>'],
        [/If (?<status>#{KEYWORD}) is active on unit or ally on the map/o,
         'If there are 1 or more unit and allies on the map with the \k<status> effect active',],
        [/unit or ally on the map with the (?=【)/, 'unit and allies on the map with the '],
        [/unit's Def is greater than foe's Def/, "unit's Def > foe's Def"],
        [/if it is unit's or ally's first combat they initiate this turn and target foe's first combat initiated against them this turn, if foe has (?<status>#{KEYWORD}) active/o,
         "if it is unit's or ally's first combat they initiate this turn, and if it is foe's first combat initiated against them this turn, " \
         'and if \k<status> is active on foe',],
        [/, if neither, (?=[XYZ] = )/, ', otherwise, '],
        [/; if neither, (?=[XYZ] = )/, '; otherwise, '],
        [/If (?<if>it is unit's first combat[^.]+?), unit attacks twice during combat, but if unit can make a follow-up attack, (?=calculates damage)/,
         'If \k<if>, unit attacks twice during combat. If \k<if>, and if unit can make a follow-up attack, ',],
        [/If both of the following conditions are met, (?<effect>reduces [^:]+?):\s+- (?<a>[^.]+)\.\s+- (?<b>[^.]+)\.\s+(?<note>\([^)]*\))/,
         ->(m) { "If #{lower(m[:a])}, and also, if #{lower(m[:b])}, #{m[:effect]} #{m[:note].sub(/\A\(Once/, '(once')}" },],
      ].freeze

      # --- the units concerned
      GROUPS = [
        [/For unit, allies within 3 spaces of unit, and allies on the map with (?<status>#{KEYWORD}) active,/o,
         'For unit and allies within 3 spaces of unit or with the \k<status> effect active,',],
        [/For unit, allies with the (?<status>#{KEYWORD}) effect active, and allies within (?<area>3 rows or 3 columns centered on unit),/o,
         'For unit and allies within \k<area> or with the \k<status> effect active,',],
        [/For unit and certain target allies, (?<rest>[^.]+?) \(target allies are allies within (?<area>3 rows or 3 columns centered on unit), or allies on the map with (?<hp>HP ≥ \d+%) at start of combat; does not stack even if both conditions are met\)/,
         'For unit and allies within \k<area> or with \k<hp>, \k<rest>',],
        [/Allies within (?<area>3 rows or 3 columns centered on unit) deal (?=\+)/, 'For allies within \k<area>, ally deals '],
        [/Grants (?<stats>#{STATS}\+\d+) to (?<allies>allies within \d+ spaces of unit) during combat and those allies can (?<rest>counterattack [^.]+)/o,
         'For \k<allies>, grants \k<stats> to ally and ally can \k<rest> during combat',],
        [/(?<=, |and )unit and allies can (?=make a follow-up attack before|counterattack regardless)/, 'unit or ally can '],
        [/(?<=grants Special cooldown count-1 )before each of (?:their|#{BOTH}) attacks/o, "to unit or ally before each of #{BOTH} attacks"],
        [/ or ally's skills and foe's skills that change attack priority/, " and foe's skills that change attack priority"],
        [/(?<=, )if Def ≥ foe's Def/, "if #{BOTH} Def ≥ foe's Def"],
        [/(?<=, and )next attack deals damage/, "#{BOTH} next attack deals damage"],
        [/Allies on the map with (?<status>#{KEYWORD}) active deal (?<deal>\+\d+ damage during combat #{NOTE})\. If Savior has not triggered, those allies attack twice/o,
         'For allies on the map with \k<status> active, ally deals \k<deal>. For allies on the map with \k<status> active, ' \
         'if Savior has not triggered, ally attacks twice',],
        [/(?<=if Savior has not triggered, )(?=attacks twice)/, 'unit or ally '],
        [/(?<=\A|\. )(?<group>For unit and allies [^.]+? decreases Spd difference necessary )(?=to make a follow-up attack)/, '\k<group>for unit or ally '],
        [/(?<group>For unit and allies [^.,]+), (?<rest>[^.]+?); damage reduction effect only applies if it is unit's or ally's first combat they initiate this turn and target foe's first combat initiated against them this turn\)/,
         ->(m) { first_combats(m[:group], m[:rest]) },],
        [/If (?<near>unit is within \d+ spaces of an ally, and if )?unit or (?<allies>allies within \d+ spaces of unit) have bonuses to #{STATS} after start-of-turn skills trigger(?:, or, if defending in Aether Raids, [^,]+)?, grants an additional (?<plus>\+\d) to each corresponding stat for unit and those allies for 1 turn \((?:calculates each stat bonus independently; )?max (?<max>\d+)(?:; calculates each stat bonus independently)?\)/o,
         ->(m) { "After start-of-turn skills trigger, #{m[:near]&.sub('and if ', '')&.sub('unit', 'if unit')}grants an additional #{m[:plus]}, up to #{m[:max]}, to each bonus on unit and #{m[:allies]}" },],
        [/(?<when>After unit acts \(if Canto triggers, after Canto\)), if there is only one ally with the highest HP among (?<allies>allies within \d+ spaces of unit who have already acted), grants another action to that ally, re-enables Canto if Canto has already been triggered, and grants (?<status>#{KEYWORD}) for one turn \(once per turn\)/o,
         ->(m) { one_ally(m) },],
        [/(?<=foes within range of unit's Special) that triggered/, ''],
        [/inflicts a penalty on foe's (?<stats>#{STATS}) and grants a bonus to foe's combat targets' \k<stats> during combat = current bonus on each of foe's stats/o,
         "inflicts penalty on foe's \\k<stats> = current bonus on each of foe's stats and grants bonus to combat target's \\k<stats> = " \
         "current bonus on each of foe's stats during combat",],
        [/(?<=necessary for )foe's target (?=to make a follow-up attack by X)/, 'combat target '],
        [/(?<=\()if target's Def > foe's Def, X = 10 \+ difference between Def stats/,
         "if combat target's Def > foe's Def, X = 10 + difference between Def stats of combat target",],
        [/After combat, for (?<to>target and foes within \d+ spaces of target), inflicts (?<items>[^.]+?) #{NEXT_ACTIONS}, and neutralizes (?<status>#{KEYWORD}) on target and those foes/o,
         "After combat, inflicts \\k<items> on \\k<to> #{NEXT_ACTIONS} and neutralizes \\k<status> on \\k<to>",],
        [/ on (?<to>target and foes within \d+ spaces of target) #{NEXT_ACTIONS} and neutralizes two Bonus effects active on those foes after combat \(excluding stat bonuses; /o,
         " on \\k<to> #{NEXT_ACTIONS} after combat. If unit initiates combat, after combat, neutralizes two 【Bonus】 effects " \
         '(excluding stat bonuses) on \k<to> (',],
      ].freeze

      # --- the effects
      EFFECTS = [
        # two amounts of the cooldown, never both
        [/(?<=\A)At start of turn, (?<max>if unit's Special cooldown count is at its maximum value), (?<effect>[^;.]+); if /,
         'At start of turn, \k<max>, \k<effect>. At start of turn, if ',],
        [/As combat begins, deals damage to foe = (?<expr>[^(.]+?) \(/, 'Deals damage to foe = \k<expr> as combat begins ('],
        [/(?<=reduces damage from foe's attacks) during combat (?<by>by \d+%)/i, ' \k<by> during combat'],
        [/ (?<note>\(excluding area-of-effect Specials\)) and if Potent Follow X% has triggered and X ≤ 99, then X = 100/,
         ' \k<note> and raises a triggered Potent Follow to 100%',],
        [/reduces damage (?=by \d+% of (?:unit's|the greater))/, "reduces damage from foe's attacks "],
        [/grants weapon-triangle advantage against and inflicts weapon-triangle disadvantage on red, blue, and green foes/i,
         ->(_) { %w[red blue green].map { |color| "grants weapon-triangle advantage against #{color} foes" }.join(', ') },],
        [/If foe initiates combat, triggers the following effects when determining weapon triangle:.+? on foe \(if number of spaces from unit's space to foe's space ≤ (?<n>\d), this effect triggers in up to 2 combat instances per turn; otherwise, this effect triggers any number of times\. (?<note>Does not affect [^)]+)\)/m,
         ->(m) { against_colors(m[:n].to_i, m[:note]) },],
        [/(?<=on foe, )unit and foe cannot make a follow-up attack/, 'unit cannot make a follow-up attack, foe cannot make a follow-up attack'],
        [/\AUnit and foe cannot counterattack/, 'Unit cannot counterattack, foe cannot counterattack'],
        [/grants (?<stat>Atk|Spd|Def|Res)\+(?<n>\d) during combat and Special cooldown charge \+1 per attack/,
         'grants \k<stat>+\k<n> to unit and grants Special cooldown charge +1 to unit per attack during combat',],
        [/restores X HP to (?:that ally as their|unit as unit's) combat begins \((?<note>[^()]*); max (?<max>\d+)% of (?:unit|ally)'s max HP \+ damage dealt to (?:unit|ally) as combat begins/,
         'restores X HP to unit up to \k<max>% as unit\'s combat begins (\k<note>',],
        [/restores (?<n>\d+)% of max HP as combat begins/, 'restores \k<n>% of maximum HP as combat begins'],
        [/(?<=\A)Boosts damage by (?<by>[^.,]+?) and restores (?<hp>\d+% of unit's maximum HP) when Special triggers/,
         'Boosts damage by \k<by>. When Special triggers, restores \k<hp>',],
        [/converts penalties on that unit or ally into bonuses, and/, 'converts stat penalties into bonuses and'],
        [/inflicts (?<stats>#{STATS})-X×(?<n>\d) and/o, "inflicts penalty on foe's \\k<stats> = X × \\k<n> and"],
        [/neutralizes (?:【Stall】|Stall) for allies on the map/, 'neutralizes 【Stall】 on allies on the map'],
        [/to (?<to>allies on the map) \((?<note>excluding unit[^)]*)\), neutralizes 【Stall】, and/,
         'to \k<to> (\k<note>), neutralizes 【Stall】 on \k<to>, and',],
        [/grants "unit can move 1 extra space" and neutralizes 【Stall】 on (?<to>allies on the map)/,
         'grants "unit can move 1 extra space" to \k<to> and neutralizes 【Stall】 on \k<to>',],
      ].freeze

      # --- the amounts, and the last conditions
      AMOUNTS = [
        [/(?<=number of times unit has attacked in the current combat)(?<rest> × \d+ \([^()]*); including current attack\)/,
         ', including this one,\k<rest>)',],
        [/difference between (?:unit's (?<stat>Atk|Spd|Def|Res) and foe's \k<stat>|(?<stat>Atk|Spd|Def|Res) stats) (?<rest>\+ \d+ \([^()]*); if unit's \k<stat> < foe's \k<stat>, treats \k<stat> difference as 0\)/,
         "unit's \\k<stat> advantage \\k<rest>)",],
        [/(?<all>reduces damage from foe's attacks by (?<n>\d+% of unit's (?:Atk|Spd|Def|Res))) and (?<special>reduces damage from foe's Specials by an additional \k<n>)(?<during> during combat)? \(in either case, (?<note>[^()]*)\)/,
         '\k<all> (\k<note>), \k<special> (\k<note>)\k<during>',],
        [/\b(?<name>[XYZ]) is (?=highest)/, '\k<name> = '],
        [/among allies on the map \(including unit\)/, 'among unit and allies on the map'],
        [/(?<=highest bonus on each stat )between (?=unit and allies on the map)/, 'among '],
        [%r{the greater of the difference between Def stats or difference between Res stats \(unit's Def/Res minus foe's Def/Res\)},
         'the greater of the Def and Res advantages of unit',],
        [/; if either of unit's stats < foe's stat, difference is treated as 0(?=\))/, ''],
        [/the greater value of the number of spaces from start position to end position of unit and the number of turns/,
         'greater of turn number and spaces moved',],
        [/unit has used (?=Assist skill)/, 'unit has used an '],
        [/number of ?【Bonus】 ?and ?【Penalty】 ?effects active on (?<who>unit|foe) (?<times>× \d+; max \d+); excludes stat bonuses and stat penalties/,
         'number of 【Bonus】 effects and 【Penalty】 effects active on \k<who>, excluding stat bonuses and stat penalties, \k<times>',],
        [/active on target and any foe (?=within \d+ spaces of target)/, 'active on target and foes '],
        [/(?<=any ally within 2 spaces) or any ally (?=within \d+ spaces that has entered combat or used)/,
         '. Unit can move to a space within 2 spaces of any ally ',],
        [/(?<=foes) inflicted with (?<status>#{KEYWORD}) (?<area>within \d+ spaces of target)/o, ' \k<area> with \k<status> active'],
      ].freeze

      TALENT = "if unit's Atk, Spd, Def, or Res ≥ ally's stat - (?<n>\\d+)(?: \\(excluding effects from 【Phantom】 ?\\))?, " \
               "grants 【Great Talent】 ?\\+(?<value>\\d+) to (?<to>ally|target ally)'s corresponding stat"
      TALENT_AROUND = /At start of turn, for (?<allies>allies within \d+ spaces of unit), #{TALENT}/o
      TALENT_ASSIST = /(?<if>If a [^,.]+? Assist skill is used by unit), #{TALENT}/o

      NO_ASSIST = 'unit has not used or been the target of an Assist skill during the current turn'
      # another action after a combat, and after an action without combat
      LONE_WOLF = /If #{NO_ASSIST}, grants another action to unit and inflicts (?<status>#{KEYWORD}) on unit and Pair Up cohort(?: through their next action)? in the following cases:\s+A\) unit initiated combat, or B\) unit took action without entering combat #{NOTE}/o

      module_function

      def normalize(text)
        text = text.gsub(TALENT_AROUND) { talents(::Regexp.last_match) }
        text = text.gsub(TALENT_ASSIST) { assist_talents(::Regexp.last_match) }
        text = text.gsub(LONE_WOLF) { lone_wolf(::Regexp.last_match) }
        [LISTS, CONDITIONS, GROUPS, EFFECTS, AMOUNTS].reduce(text) { |result, wordings| rewrite(result, wordings) }
      end

      def rewrite(text, wordings)
        wordings.reduce(text) do |result, (from, to)|
          to.is_a?(Proc) ? result.gsub(from) { to.call(::Regexp.last_match) } : result.gsub(from, to)
        end
      end

      def lower(text)
        text.squeeze(' ').strip.sub(/\A./, &:downcase)
      end

      # one sentence for each stat
      def talents(match)
        OWN_STATS.map do |stat|
          "At start of turn, grants #{stat} 【Great Talent】+#{match[:value]} to #{match[:allies]} with " \
            "#{stat} ≤ unit's #{stat}+#{match[:n]}"
        end.join('. ')
      end

      def assist_talents(match)
        OWN_STATS.map do |stat|
          "#{match[:if]}, if unit's #{stat} ≥ target ally's #{stat}-#{match[:n]}, " \
            "grants #{stat} 【Great Talent】+#{match[:value]} to target ally"
        end.join('. ')
      end

      def lone_wolf(match)
        effects = "if #{NO_ASSIST}, grants another action to unit and inflicts #{match[:status]} on unit (once per turn)"
        "After combat, if unit initiates combat, and #{effects}. After unit acts without entering combat, #{effects}"
      end

      def one_ally(match)
        ally = "the one ally with the highest HP among #{match[:allies]}"
        ["grants another action to #{ally}", "re-enables Canto for #{ally}", "grants #{match[:status]} to #{ally} for 1 turn"]
          .map { |effect| "#{match[:when]}, #{effect} (once per turn)" }.join('. ')
      end

      # the limit of the damage only concerns some of the combats
      def first_combats(group, rest)
        others, limit = rest.split(/, and (?=reduces damage from foe's first attack to a maximum of)/)
        "#{group}, #{others} during combat. #{group}, if it is unit's or ally's first combat they initiate this turn, " \
          "and if it is foe's first combat initiated against them this turn, #{limit})"
      end

      # `if foe is counted as red, unit is counted as blue; ...; if foe is counted as colorless, ...`: always an advantage
      def against_colors(spaces, note)
        advantages = %w[red green colorless].map { |color| "grants weapon-triangle advantage against #{color} foes" }.join(', ')
        far = "foe initiates combat and the number of spaces from unit's space to foe's space ≥ #{spaces + 1}"
        near = "it is unit's first or second combat this turn initiated by foe where the number of spaces from unit's space " \
               "to foe's space ≤ #{spaces}"
        "If #{far}, or if #{near}, #{advantages} during combat (#{lower(note)})"
      end
    end
  end
end
