# frozen_string_literal: true

RSpec.describe FehSkillEffects::Description::OnMap do
  def sentence(text)
    FehSkillEffects::Description.parse(text)['body'].flatten.first
  end

  let(:snag) do
    'If a movement Assist skill is used by unit or targets unit, inflicts Spd/Def-7 on nearest foes within 4 ' \
      'spaces of both unit and target ally after movement and on foes within 2 spaces of those foes equipped ' \
      'with a skill that can trigger the Savior effect through their next actions.'
  end

  it 'reads another action for an ally after its combat' do
    text = "If unit's support partner or ally within 3 spaces of unit initiates combat, " \
           'grants another action to that ally after combat (once per turn).'
    condition = { 'type' => 'ally_initiates', 'within' => 3, 'or_partner' => true }
    expect(sentence(text)).to include('timing' => 'after_ally_combat', 'if' => condition)
  end

  it 'reads another action for the unit after the combat of an ally' do
    text = 'After unit acts, if an ally within 3 spaces of unit enters into combat, ' \
           "grants another action to unit after ally's combat, " \
           'and if Canto has already been triggered, re-enables Canto.'
    expect(sentence(text)['if']['all'].last).to eq('type' => 'ally_fights', 'within' => 3)
  end

  it 'reads the foes near both units of an Assist' do
    target = sentence(snag)['effects'].first['target']
    expect(target).to eq('who' => 'nearest_foes', 'within' => 4, 'of' => 'unit_and_target', 'splash' => 2,
                         'splash_savior_skill' => true,)
  end

  it 'reads the bonuses exchanged by an Assist' do
    text = 'Grants any【Bonus】active on unit to target ally, and any active on target ally to unit.'
    from = sentence(text)['effects'].map { |effect| effect['from'] }
    expect(from).to eq(['unit', { 'who' => 'target_ally' }])
  end

  it 'reads the highest bonus of the target' do
    text = "If Sing or Dance is used, grants bonus to target's Atk/Spd/Def/Res = " \
           'highest bonus on target ally for 1 turn.'
    value = sentence(text)['effects'].first['items'].first['value']
    expect(value['formula']).to eq('highest' => 'bonus', 'of' => 'target_ally')
  end

  it 'reads the units on the map with a status' do
    text = 'Grants Def+6 to target ally for 1 turn, and also, when there is no ally on the map with' \
           '【Physical Twin Save】(including unit and target ally), grants【Physical Twin Save】to target ally for 1 turn.'
    condition = { 'type' => 'ally_on_map', 'status' => 'Physical Twin Save', 'include' => 'unit', 'negated' => true }
    expect(sentence(text)['also'].first['if']).to eq(condition)
  end

  it 'reads what Stall takes back' do
    text = 'If【Stall】is active on unit after start-of-turn skills trigger, ' \
           'neutralizes "unit can move 1 extra space" on unit.'
    effects = [{ 'type' => 'neutralize_extra_movement' }]
    expect(sentence(text)).to include('timing' => 'after_start_of_turn', 'effects' => effects)
  end

  it 'keeps both limits of Canto' do
    effect = sentence('Enables Canto (Dist., Max 3, Min 1).')['effects'].first
    expect(effect['keyword']).to eq('Canto (Dist.; Max 3, Min 1)')
  end
end
