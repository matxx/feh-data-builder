# frozen_string_literal: true

module FehSkillEffects
  module Description
    # The turns of phrase about each unit of a group, written like the others:
    # - `Inflicts Atk-4 on foes within 3 rows ..., and those foes suffer +5 damage during combat` =>
    #   `For foes within 3 rows ..., inflicts Atk-4 on foe and foe suffers +5 damage during combat`;
    # - in `For unit and allies ...`: `unit and ally deal +5 damage`, `if their Spd > foe's Spd`...
    module Groups
      STATS = Vocabulary::STATS
      BOTH = "unit's or ally's"
      FOES = '(?<foes>foes (?:within|on the map)[^.,]*?)'
      # what the sentence then tells about `those foes` => the same about `foe`
      THOSE_FOES = {
        /neutralizes effects that grant "Special cooldown charge \+X" to those foes/ =>
          'neutralizes effects that grant "Special cooldown charge +X" to foe',
        /those foes suffer guaranteed follow-up attacks/ => 'foe suffers a guaranteed follow-up attack',
        /those foes suffer (?=\+\d+ damage)/ => 'foe suffers ',
        /those foes cannot make a follow-up attack/ => 'foe cannot make a follow-up attack',
        /neutralizes bonuses to (?<stats>#{STATS}) for those foes/o => "neutralizes foe's bonuses to \\k<stats>",
      }.freeze
      PATTERN = Regexp.union(THOSE_FOES.keys).source.gsub('?<stats>', '?:')
      INFLICTS = /Inflicts (?<items>#{STATS}-\w+) on #{FOES} ?,? and (?<rest>(?:#{PATTERN})[^.(]*?) during (?:their )?combat/o

      # `-X (max 7) during combat ... (...; X = <definition>)`: the limit goes with the definition
      LATE_LIMIT = /(?<=[+-]X) \(max (?<max>\d+)\)(?<between>[^.]*?X = [^;)]+?)(?=[;)])/
      WORDINGS = [
        [/ during combat and (?=those foes cannot)/, ' during combat, and '],
        [/For each foe within (?<n>\d+) spaces of unit, unit can move to (?:any of )?the nearest spaces (?<where>adjacent to|that are \w+ spaces away from) that foe/,
         'Unit can move to the nearest spaces \k<where> a foe within \k<n> spaces',],
        [/(?<=, and |, )those foes cannot recover HP(?= during or after combat)/, 'foe cannot recover HP'],
        [LATE_LIMIT, '\k<between>; max \k<max>'],
        [/\bAllies on the map with ?(?<status>【[^】]+】) ?active deal \+(?<n>\d+) damage/,
         'For allies on the map with the \k<status> effect active, ally deals +\k<n> damage',],
        [/\bunit (?:and|or) ally deals? (?=\+)/, 'unit or ally deals '],
        [/(?<=initiates combat), ally's HP > 1, and (?=foe would reduce)/, " and ally's HP > 1 and "],
        [/,(?= and unit's HP > 1 and foe would)/, ''],
        [/\bif their (?=(?:Atk|Spd|Def|Res) [≥>])/, "if #{BOTH} "],
        [/(?<=can trigger )their Special/, "unit's Special"],
        [/\. Also, (?=if unit's or ally's)/, ', and also, '],
        [/(?<=charge -X" on )unit and allies/, 'unit or ally'],
        [/(?<=attacks and effects that prevent )ally's(?= follow-up attacks)/, BOTH],
        [/restores (?<n>\d+)% of maximum HP as combat begins/, "restores \\k<n>% of #{BOTH} maximum HP as unit's or ally's combat begins"],
        [/restores (?<n>\d+)% of unit's or ally's max(?:imum)? HP as their combat begins/,
         "restores \\k<n>% of #{BOTH} maximum HP as unit's or ally's combat begins",],
        # reductions which do not say of which damage
        [/reduces damage (?:dealt to unit )?by (?<more>an additional )?(?<n>[^.(]+?) when foe's attack triggers foe's Special/i,
         "reduces damage from foe's Specials by \\k<more>\\k<n>",],
        [/(?:when|if) foe's attack triggers foe's Special, reduces damage (?:dealt to unit )?by/i, "reduces damage from foe's Specials by"],
        [/reduces damage by an additional (?=[\dXYZ])/, "reduces damage from foe's attacks by an additional "],
        [/reduces damage dealt to unit by (?=[XYZ]\b)/, "reduces damage from foe's attacks by "],
      ].freeze

      module_function

      def normalize(text)
        text = text.gsub(INFLICTS) do
          match = ::Regexp.last_match
          rest = THOSE_FOES.reduce(match[:rest]) { |result, (from, to)| result.gsub(from, to) }
          "For #{match[:foes]}, inflicts #{match[:items]} on foe and #{rest} during combat"
        end
        text = WORDINGS.reduce(text) { |result, (from, to)| result.gsub(from, to) }
        text.gsub(/(?<=\A|\. )reduces damage from foe's Specials/, "Reduces damage from foe's Specials")
      end
    end
  end
end
