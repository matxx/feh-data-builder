# frozen_string_literal: true

# Sentences read wrong until the simulator was compared with the game.
RSpec.describe FehSkillEffects::Description do
  def sentences(text)
    described_class.parse(text)['body'].flatten
  end

  def effects(text)
    sentences(text).flat_map { |node| node['effects'] }
  end

  it 'restores a part of the maximum HP, not of the current HP' do
    text = "Restores 40% of unit's maximum HP as unit's combat begins."
    expect(effects(text).first.dig('value', 'formula')).to eq('percent' => 40, 'term' => { 'max_hp' => 'unit' })
  end

  it 'restores a part of the maximum HP after combat' do
    text = "After combat initiated by unit, restores 50% of unit's maximum HP."
    expect(effects(text).first.dig('value', 'formula', 'term')).to eq('max_hp' => 'unit')
  end

  it 'separates the target of a penalty from who cannot follow up' do
    text = 'Inflicts Atk/Def-4 on foe, unit and foe cannot make a follow-up attack during combat.'
    expect(effects(text).map { |e| e['who'] || e.dig('target', 'who') }).to eq(%w[foe unit foe])
  end

  it 'reads that nobody counterattacks' do
    expect(effects('Unit and foe cannot counterattack.').map { |e| e.slice('type', 'who').values })
      .to eq([%w[prevent_counter unit], %w[prevent_counter foe]])
  end

  it 'reads the Breath skills' do
    text = 'If foe initiates combat, grants Def+4 during combat and Special cooldown charge +1 per attack.'
    expect(effects(text).map { |e| e['type'] }).to eq(%w[grant special_charge])
  end

  it 'reads a status inflicted on the foe as a condition' do
    text = 'If【Discord】is inflicted on foe, unit makes a guaranteed follow-up attack during combat.'
    expect(sentences(text).first['if']).to eq('type' => 'status_active', 'who' => 'foe', 'status' => 'Discord')
  end

  it 'counts the bonuses and penalties of the foe' do
    text = 'Inflicts Res-X on foe during combat (X = number of【Bonus】and【Penalty】effects active on foe × 4; max 16; ' \
           'excludes stat bonuses and stat penalties).'
    formula = sentences(text).first.dig('variables', 'X', 'cases', 0, 'value', 'formula')
    expect(formula['product'].first['sum'].map { |node| node['statuses'] }).to eq(%w[bonus penalty])
  end

  it 'limits what is healed as combat begins' do
    text = "For allies within 2 spaces of unit, restores X HP to that ally as their combat begins (X = 20% of ally's " \
           "max HP; max 40% of ally's max HP + damage dealt to ally as combat begins)."
    expect(effects(text).first).to include('type' => 'precombat_heal', 'max_percent' => 40)
  end

  it 'reads a difference which cannot be negative' do
    text = "Deals damage = difference between unit's Spd and foe's Spd + 5 (max 15; excluding area-of-effect " \
           "Specials; if unit's Spd < foe's Spd, treats Spd difference as 0)."
    expect(effects(text).first['value'])
      .to include('max' => 15, 'formula' => { 'sum' => [{ 'difference' => 'spd', 'min' => 0 }, 5] })
  end

  it 'gives a note about either case to both reductions' do
    text = "Grants Atk+5 to unit, reduces damage from foe's attacks by 20% of unit's Spd and reduces damage from " \
           "foe's Specials by an additional 20% of unit's Spd during combat (in either case, " \
           'including area-of-effect Specials; excluding Røkkr area-of-effect Specials).'
    expect(effects(text).drop(1).map { |e| e['aoe'] }).to eq([true, true])
  end

  it 'reads who a Spd is compared to' do
    text = "If a skill compares unit's Spd to a foe or ally's Spd, treats unit's Spd as if granted +7."
    expect(sentences(text).first['if']).to eq('type' => 'stat_check', 'stat' => 'spd')
  end
end
