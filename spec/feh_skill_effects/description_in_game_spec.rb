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
end
