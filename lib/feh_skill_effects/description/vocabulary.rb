# frozen_string_literal: true

module FehSkillEffects
  module Description
    # Words and phrases shared by the condition, target and effect grammars.
    module Vocabulary
      STAT_NAMES = { 'HP' => 'hp', 'Atk' => 'atk', 'Spd' => 'spd', 'Def' => 'def', 'Res' => 'res' }.freeze
      STATS = '(?:HP|Atk|Spd|Def|Res)(?:/(?:HP|Atk|Spd|Def|Res))*'
      # an amount: a number or a variable defined in a note (X, Y...)
      AMOUNT = '(?:\d+|[XYZ])'
      # a keyword defined in the glossary, or a known unbracketed status
      KEYWORD = '【[^】]+】'

      # the text that starts each effect of a list
      EFFECT_START = Regexp.union(
        /grants\b/i, /inflicts\b/i, /restores\b/i, /reduces\b/i, /neutralizes\b/i,
        # those of the `Uniques`, which use this vocabulary
        /protects the action\b/i, /drops (?=【)/i,
        /ends the action of\b|protects the bonuses\b|allies can move to any space\b|damage is reduced to 0\b|removes the Divine Vein\b/i,
        /destroys (?:foe's|(?:nearest )?offensive structure)\b|resets Special cooldown of\b|converts (?:bonuses|stat penalties) on\b|prevents foe's Specials that\b|during a follow-up attack, prevents\b|ends the action\b/i,
        Assists::START, Savior::START, AfterCombat::START, /applies(?= ?【?Divine Vein)/i, /accelerates\b/i, /enables\b/i, /triggers\b/i, /disables\b/i, /calculates\b/i,
        /boosts\b/i, /reverses weapon-triangle\b/i, /allies within \d+ spaces(?: of unit)? can move\b/i, /treats\b/i, /deals\b/i, /slows\b/i, /removes\b/i, /cancels\b/i, /re-enables\b/i,
        /any "reduces damage by X%" effect that can be triggered (?:only once|a limited number of times)\b/i, /raises a triggered Potent Follow\b/, /converts stat penalties\b/i,
        /foes with Range = \d cannot\b/i, /foes cannot (?:move through|warp)\b/i,
        # with `unit and`: the list of effects is also split before these starts
        # (`infantry and armored allies` is one group)
        /(?<!infantry and )(?<!unit and )(?:infantry and armored|flying) allies within \d+ spaces can move\b/i,
        /unit and (?:adjacent )?(?:(?:infantry|armored|cavalry|flying|and),? )+allies(?: within \d+ spaces)? can move\b/i,
        /foes in an? (?:area near|wide area around) target take damage\b/i, /(?:in|de)creases Spd difference\b/i, /(?:in|de)creases the Spd difference\b/i,
        /(?:unit|foe|target|target ally|the ally|that ally) (?:deals|makes|can|cannot|attacks|takes|suffers|recovers|moves|is granted|transforms|survives)\b/i,
        /ally's first attack deals\b/i,
        /(?:unit or ally|ally) (?:deals|makes|attacks twice|survives|can)\b/i,
        /(?:unit's|foe's|unit's or ally's) (?:attacks|Special|first attack|first follow-up attack|next attack|Potent Follow)\b/i,
      ).freeze

      module_function

      def stats(text)
        text.split('/').map { |name| STAT_NAMES.fetch(name) }
      end

      def amount(text)
        text.match?(/\A\d+\z/) ? text.to_i : text
      end

      def keyword(text)
        text.delete_prefix('【').delete_suffix('】')
      end
    end
  end
end
