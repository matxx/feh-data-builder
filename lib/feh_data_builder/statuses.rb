# frozen_string_literal: true

module FehDataBuilder
  # Build `statuses.json`: the icon of each status that a skill can give, in the grid `Icon_Enhance.png` of the sprite
  # sheet `Status`.
  #
  # The game numbers its statuses: `MID_ENHANCE_HELP_48` is the short text of the 48th, but no file gives its name. This
  # table does: add the statuses of a game update to it, `bin/export` warns about the ones it does not have.
  #
  # => { 'Sabotage' => { 'icon' => 53, 'help' => 'Inflicts penalties = ...' }, ... }
  #
  # The keys are the names of the statuses in the effects or, without a name, the quoted text (`effect`).
  class Statuses
    NUMBERS = {
      'Gravity' => 0, 'Panic' => 1, 'Mobility increased' => 3, 'Triangle Adept' => 4, 'Guard' => 5, 'Air Orders' => 6,
      'Isolation' => 7, 'Bonus Doubler' => 9, 'Dominance' => 12, 'Resonance: Blades' => 13, 'Desperation' => 14,
      'Resonance: Shields' => 15, 'Vantage' => 16, 'Deep Wounds' => 17, 'Fallen Star' => 18, 'Dodge' => 21,
      'Triangle Attack' => 23, 'Null Panic' => 24, 'Cancel Affinity' => 25, 'Stall' => 26, 'Null Follow-Up' => 27,
      'Pathfinder' => 28, 'False Start' => 29, 'Grand Strategy' => 31, 'Canto Control' => 32, 'En Garde' => 33,
      'Treachery' => 35, 'Warp Bubble' => 36, 'Charge' => 37, 'Exposure' => 38, 'Canto (1)' => 39,
      'Foe Penalty Doubler' => 40, 'Undefended' => 41, 'Feud' => 42, 'Dual Strike' => 43, 'Hexblade' => 47,
      'Sabotage' => 48, 'Discord' => 49, 'Assign Decoy' => 50, 'Rally Spectrum' => 51, 'Deep Star' => 52, 'Ploy' => 53,
      'Schism' => 54, 'Incited' => 56, "Time's Gate" => 57, "Time's Grip" => 60, 'Hush Spectrum' => 62,
      'Essence Drain' => 63, 'Share Spoils' => 64, 'Frozen' => 65, 'Bulwark' => 66, 'Bonded' => 67,
      'Divine Nectar' => 68, 'Paranoia' => 69, 'Gallop' => 70, 'Future Witness' => 71, 'Anathema' => 72, 'Dosage' => 73,
      'Empathy' => 74, 'Divinely Inspiring' => 75, 'Preempt Pulse' => 76, 'Potent Follow' => 78, 'Salvage' => 79,
      'Draconic Hex' => 80, 'Fire Emblem' => 81, 'Fell Spirit' => 82, 'Imbue' => 84, 'Reflex' => 85,
      'Foresight Snare' => 86, 'Share Spoils+' => 87, 'Fringe Bonus' => 88, 'Magic Twin Save' => 89,
      "Prof's Guidance" => 90, 'Creation Pulse' => 91, 'Spd Shackle' => 92, 'Res Shackle' => 93, 'Change of Fate' => 94,
      'Def Shackle' => 95, 'Range: 2 Style' => 96, 'Assign Decoy Twin' => 97, 'Radiant Hero' => 98, 'True Charge' => 99,
      'Atk Liberate' => 100, 'Res Liberate' => 101, 'Coax' => 102, 'Truly Incited' => 103, 'Spd Liberate' => 104,
      'Physical Twin Save' => 105, 'Pulse Follow' => 106, 'Drain Cancel' => 107, 'Collapsed Star' => 108,
      'Atk Shackle' => 109, 'Dark Emblem' => 110, 'Def Liberate' => 111, 'Relax' => 112, "Prof's Guidance Skill" => 113,
      'Null Foresight Snare' => 114, 'Perform' => 115, 'Union' => 116, 'Inevitable Death' => 117,
      'Laws of Sacae' => 118, 'Time Dilation' => 119, 'Null Undefended' => 120, 'Goddess of Fate' => 121,
    }.freeze
    # the statuses without a name, which skills word in several ways
    TEXTS = {
      /\AUnit cannot counterattack/ => 2,
      /\AUnit can move 1 extra space/ => 3,
      /\AIf unit has weapon-triangle advantage, boosts Atk by 20%/ => 4,
      /\AInflicts Special cooldown charge -1 / => 5,
      /\AUnit can move to a space adjacent to an(?:y)? ally within 2 spaces/ => 6,
      /\AEffective against dragons/ => 8,
      /\ANeutralizes "effective against dragons" bonuses/ => 10,
      /\ANeutralizes "effective against armored" bonuses/ => 11,
      /\AFoe cannot make a follow-up attack/ => 19,
      /\ANeutralizes "effective against flying" bonuses/ => 20,
      /\AIf unit initiates combat, unit makes a guaranteed follow-up attack/ => 22,
      /\ANeutralizes foe's bonuses/ => 30,
      /\A(?:Grants )?Special cooldown charge \+1 / => 34,
      /\AUnit cannot be slowed by terrain/ => 44,
      /\AReduces damage from area-of-effect Specials by 80%/ => 45,
      /\ANeutralizes (?:penalties on unit|unit's penalties)/ => 46,
      /\ANeutralizes non-Special "if foe would reduce unit's HP to 0, unit survives with 1 HP" effects/ => 55,
      /\AIf unit initiates combat, reduces damage from foe's first attack (?:during combat )?by 40%/ => 58,
      /\AReduces the percentage of foe's non-Special "reduce damage by X%" skills by 50%/ => 59,
      /\AAfter start-of-turn skills trigger, action ends immediately/ => 61,
      /\AIncreases Spd difference necessary for foe to make a follow-up attack by 10/ => 77,
      /\AUnit makes a guaranteed follow-up attack during combat/ => 83,
    }.freeze
    # what the skills write, for the name that the parser gives to it
    WORDINGS = { 'Mobility increased' => 'Unit can move 1 extra space' }.freeze
    # the grid has other icons, before the statuses with these numbers: the stat bonuses and the stat penalties, a Pair
    # Up partner, then the additional slot and the extra actions of some modes
    OTHER_ICONS = [0, 0, 7, 10, 16, 74].freeze

    attr_reader :unknown

    # `entries` are the ones of FehDataBuilder::Export
    def initialize(assets, entries)
      @assets = assets
      @entries = entries
      @unknown = []
    end

    def data
      @unknown = []
      # those which come from a structure or from another status are only in the table
      (NUMBERS.keys + given).uniq.sort.filter_map do |name|
        number = self.class.number(name)
        number ? [name, row(name, number)] : (@unknown << name) && nil
      end.to_h
    end

    def self.number(name)
      NUMBERS[name] || TEXTS.find { |pattern, _| pattern.match?(name) }&.last
    end

    def self.icon(number) = number + OTHER_ICONS.count { |first| first <= number }

    private

    def row(name, number)
      { 'icon' => self.class.icon(number), 'text' => WORDINGS[name],
        'help' => messages.fetch("MID_ENHANCE_HELP_#{number}").split.join(' '), }.compact
    end

    # some are in the messages of the menus
    def messages
      @messages ||= @assets.menu_messages.merge(@assets.messages)
    end

    # the statuses that the skills give
    def given
      found = Set.new
      @entries.map { |entry| entry['effects'] }.uniq.each { |effects| collect(effects, found) }
      found.to_a
    end

    def collect(node, found)
      case node
      when Array then node.each { |item| collect(item, found) }
      when Hash
        found.merge(items(node)) if %w[grant inflict].include?(node['type'])
        node.each_value { |value| collect(value, found) }
      end
    end

    def items(node)
      Array(node['items']).filter_map do |item|
        case item['type']
        when 'status' then item['status']
        when 'effect' then item['effect']
        end
      end
    end
  end
end
