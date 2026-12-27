# frozen_string_literal: true

module FehSkillEffects
  module Description
    # The attacks a damage reduction applies to: `attacks during combat and from area-of-effect Specials`.
    #
    # => { 'strikes' => 'all', 'aoe' => true }
    #
    # - `strikes`: `all`, `first`, `follow_up`, `second_onward`, `next`, `adjacent` (a Special which only blocks
    #   adjacent foes) or `none`;
    # - `special`: only the strikes where the foe's Special triggers;
    # - `aoe`: also area-of-effect Specials.
    # {} when a part is not understood.
    module Sources
      ROKKR = /\s*\(excluding Røkkr area-of-effect Specials\)/
      AOE = "(?:foe's )?area-of-effect Specials"
      STRIKES = {
        'attacks' => 'all', "foe's attack" => 'all', "foe's attacks" => 'all', "foe's first attack" => 'first',
        "foe's first attacks" => 'first', "foe's follow-up attack" => 'follow_up',
        "foe's second attack onward" => 'second_onward', "foe's next attack" => 'next',
        "the second strike of foe's first attack" => 'second_of_first',
        "an adjacent foe's attack" => 'adjacent',
      }.freeze

      module_function

      def parse(text)
        text = text.gsub(ROKKR, '').delete_suffix(' (excluding area-of-effect Specials)')
        return { 'strikes' => 'none', 'aoe' => true } if text.match?(/\A#{AOE}\z/o)

        source = without_aoe(text)
        strikes = strikes((source || text).delete_suffix(' during combat'))
        strikes && source ? strikes.merge('aoe' => true) : strikes || {}
      end

      # the attacks named with the area-of-effect Specials, or nil
      def without_aoe(text)
        before = text.match(/ and (?:from )?#{AOE}\z/o)
        before ? before.pre_match : text.match(/\A#{AOE} and (?:from )?/o)&.post_match
      end

      def strikes(source)
        return { 'strikes' => 'all', 'special' => true } if source.match?(/\Afoe's Specials?\z/)

        { 'strikes' => STRIKES[source] } if STRIKES.key?(source)
      end
    end
  end
end
