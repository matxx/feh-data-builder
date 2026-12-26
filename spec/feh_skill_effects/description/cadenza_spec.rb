# frozen_string_literal: true

RSpec.describe FehSkillEffects::Description::Cadenza do
  def sentences(text)
    FehSkillEffects::Description.parse(text)['body'].flatten
  end

  def cadenza(text)
    sentences(text).flat_map { |node| node['effects'] }.find { |effect| effect['type'] == 'cadenza' }
  end

  it 'reads an area as wide as the attack range' do
    text = 'If unit initiates combat, enables 【Cadenza】 against any foe within X spaces of unit after combat ' \
           "(excluding after 【Cadenza】; X = unit's attack range +1; once per turn)."
    expect(cadenza(text))
      .to eq('type' => 'cadenza', 'area' => { 'of' => 'unit', 'range_plus' => 1 }, 'per_turn' => 1)
  end

  it 'reads the Cadenza which another Cadenza enables' do
    text = "After combat and after subsequent 【Cadenza】 combat, if unit's Special triggered before initial combat, " \
           "enables 【Cadenza】 against any foe within a distance equal to the range of unit's area-of-effect " \
           'Special (up to twice per turn).'
    expect(cadenza(text))
      .to eq('type' => 'cadenza', 'area' => { 'of' => 'target', 'special' => true }, 'repeats' => true, 'per_turn' => 2)
  end

  it 'reads the damage of the first follow-up attack' do
    text = "If unit has triggered 【Cadenza】, unit's first follow-up deals damage = 80% of unit's Def during combat."
    expect(sentences(text).first['effects'].first)
      .to include('type' => 'damage', 'on' => 'first_follow_up')
  end

  it 'reads the condition on a previous Cadenza' do
    text = "If unit has triggered 【Cadenza】, unit's first follow-up deals damage = 80% of unit's Def during combat."
    expect(sentences(text).first['if']).to eq('type' => 'cadenza', 'who' => 'unit')
  end

  it 'reads how many foes a Special hits' do
    text = 'If unit deals damage to 2 or more foes at the same time using a Special (including target; including ' \
           'foes dealt 0 damage), grants another action to unit after combat.'
    expect(sentences(text).first['if']).to include('type' => 'special_hits', 'op' => '≥', 'value' => 2)
  end

  it 'reads the area of a Cadenza given to the whole team' do
    text = 'If unit or ally on the map initiates combat and the Feud effect triggers on foe during that combat, ' \
           'enables【Cadenza】against any foe within Z spaces of unit or ally after combat (excluding after ' \
           '【Cadenza】; Z = attack range of unit or ally who triggers Cadenza +1; once per turn for the whole team).'
    expect(cadenza(text)).to include('area' => { 'of' => 'unit', 'range_plus' => 1 }, 'shared' => true)
  end
end
