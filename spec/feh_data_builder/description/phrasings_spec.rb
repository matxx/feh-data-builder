# frozen_string_literal: true

RSpec.describe FehDataBuilder::Description::Phrasings do
  def sentences(text)
    FehDataBuilder::Description.parse(text)['body'].flatten
  end

  def effects(text)
    sentences(text).flat_map { |node| node['effects'] }
  end

  it 'reads the amounts of a cooldown at its maximum as two sentences' do
    text = "At start of turn, if unit's Special cooldown count is at its maximum value, grants Special cooldown " \
           "count-2 to unit; if unit's Special cooldown count is at its maximum value - 1, grants Special cooldown " \
           'count-1 to unit.'
    expect(sentences(text).map { |node| node['if']['minus'] }).to eq([nil, 1])
  end

  it 'reads the damage dealt as combat begins' do
    text = "As combat begins, deals damage to foe = X% of foe's Atk (if unit's Def > foe's Def, X = 30; otherwise, " \
           'X = 15; activates only when unit can attack in combat).'
    expect(effects(text).map { |effect| effect['type'] }).to eq(['precombat_damage'])
  end

  it 'counts the current attack when the text says so' do
    text = 'Unit deals damage during combat = number of times unit has attacked in the current combat × 5 (excluding ' \
           'area-of-effect Specials; including current attack).'
    expect(effects(text).first.dig('value', 'formula'))
      .to eq('product' => [{ 'sum' => [{ 'strikes' => 'unit' }, 1] }, 5])
  end

  [
    'area-of effect Specials', 'area of-effect Specials', 'area- of-effect Specials',
  ].each do |spelling|
    it "reads #{spelling} as area-of-effect Specials" do
      expect(sentences("Unit deals +5 damage during combat (excluding #{spelling})."))
        .to eq(sentences('Unit deals +5 damage during combat (excluding area-of-effect Specials).'))
    end
  end

  [
    'excludes area-of-effect Specials', 'except when dealing damage with area-of-effect Specials',
    'excluding when dealing damage with an area-of-effect Special',
  ].each do |note|
    it "writes the note (#{note}) in the usual way" do
      expect(sentences("Unit deals +5 damage during combat (#{note})."))
        .to eq(sentences('Unit deals +5 damage during combat (excluding area-of-effect Specials).'))
    end
  end

  it 'reads a second use of the damage reductions of a Special' do
    text = 'Any "reduces damage by X%" effect that can be triggered only once per combat by unit\'s equipped Special ' \
           'skill can be triggered up to twice per combat.'
    expect(effects(text)).to eq([{ 'type' => 'special_reduction_uses', 'times' => 2 }])
  end

  it 'reads another stat used instead of Atk' do
    text = "When unit's Special triggers, calculates damage using 150% of unit's Res instead of the value of unit's " \
           'Atk.'
    expect(effects(text).first).to include('type' => 'attack_with', 'stat' => 'res', 'percent' => 150)
  end

  it 'reads the status which a group cannot have' do
    text = 'Unit and allies within 3 rows or 3 columns centered on unit cannot be inflicted with【Feud】.'
    expect(effects(text).first).to include('type' => 'immune', 'statuses' => ['Feud'])
  end

  it 'reads a cooldown before every attack of a group' do
    text = 'For unit and allies within 2 spaces of unit, grants Special cooldown count-1 before each of their ' \
           'attacks during combat.'
    expect(effects(text).first).to include('value' => -1, 'before' => a_string_starting_with('each'))
  end

  it 'reads the bonuses which grow at the start of the turn' do
    text = 'If unit or allies within 2 spaces of unit have bonuses to Atk/Spd/Def/Res after start-of-turn skills ' \
           'trigger, grants an additional +3 to each corresponding stat for unit and those allies for 1 turn (max ' \
           '10; calculates each stat bonus independently).'
    expect(effects(text).first).to include('type' => 'additional_bonus', 'value' => 3, 'max' => 10)
  end

  it 'reads the actions without combat' do
    text = 'If unit has not used or been the target of an Assist skill during the current turn, grants another ' \
           'action to unit and inflicts【Isolation】on unit and Pair Up cohort through their next action in the ' \
           'following cases: A) unit initiated combat, or B) unit took action without entering combat (takes ' \
           'priority over Canto; once per turn, with A and B counted separately).'
    expect(sentences(text).map { |node| node['timing'] || node['scope'] }).to include('after_action_without_combat')
  end
end
