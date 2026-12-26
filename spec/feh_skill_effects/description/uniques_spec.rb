# frozen_string_literal: true

RSpec.describe FehSkillEffects::Description::Uniques do
  def sentences(text)
    FehSkillEffects::Description.parse(text)['body'].flatten
  end

  def effects(text)
    sentences(text).flat_map { |node| node['effects'] }
  end

  def limits(text)
    sentences(text).map { |node| node.values_at('uses', 'uses_per') }
  end

  let(:once_per_map) do
    "(effect only triggers for player's team once per map and does not stack with non-Special effects that allow " \
      "unit to survive with 1 HP if foe's attack would reduce unit's HP to 0; when any other such effect triggers on " \
      'an ally granted this effect, this effect will trigger too)'
  end

  it 'reads the highest foes as one sentence for each stat' do
    text = 'At start of turn, if any foes have the highest Atk or Res on the enemy team, inflicts -7 on the ' \
           'corresponding stat of those foes and foes within 2 spaces of those foes through their next actions.'
    expect(effects(text).map { |effect| effect['target'] })
      .to eq([%w[atk], %w[res]].map { |stat| { 'who' => 'foes', 'highest' => stat, 'splash' => 2 } })
  end

  it 'reads a miracle which works once per map' do
    text = 'Grants "if unit\'s HP > 1 and foe would reduce unit\'s HP to 0 during combat, unit survives with 1 HP ' \
           "and after combat, restores 99 HP to unit\" to allies within 3 spaces of unit #{once_per_map}."
    expect(limits(text)).to eq([[1, 'map']])
  end

  it 'gives the HP of a miracle to the ally' do
    text = "For allies within 3 spaces of unit, if ally's HP > 1 and foe would reduce ally's HP to 0 during combat, " \
           'ally survives with 1 HP, and after combat, restores 40 HP and grants Atk/Spd【Great Talent】+10 to ally.'
    expect(sentences(text).first['also'].first['effects'].map { |effect| effect['target']['who'] }).to eq(%w[ally ally])
  end

  it 'does not read the limit of another skill' do
    text = 'Unit deals +7 damage during combat (includes effects such as the "once per combat" from Armored Floe).'
    expect(limits(text)).to eq([[nil, nil]])
  end

  it 'reads the least damage of an attack' do
    text = "For unit's first attack during combat, if damage dealt prior to damage reduction calculation < foe's HP " \
           "- 1, sets damage before damage reduction as foe's HP - 1."
    expect(effects(text)).to eq([{ 'type' => 'minimum_damage', 'foe_hp_minus' => 1, 'on' => 'first' }])
  end

  it 'reads another reduction for consecutive attacks' do
    text = "Reduces damage from foe's attacks by 40%, but if unit receives consecutive attacks, reduces damage from " \
           "foe's second attack onward by 70% during combat."
    expect(effects(text).first).to include('percent' => 40, 'consecutive' => 70)
  end

  it 'reads the foes in line which lose their action' do
    text = "After foes' start-of-turn skills trigger, for the closest foes in cardinal directions of unit, if unit's " \
           "Res ≥ foe's Res+X (X = distance from unit to foe × 3, -5) and【Time's Grip】is not active on foe, that " \
           "foe's action ends immediately and inflicts【Gravity】on that foe."
    expect(effects(text).first['target']).to include('cardinal' => true, 'without' => "Time's Grip")
  end

  it 'reads the defeat of an ally as a moment' do
    text = 'If foe initiates combat against an ally on the map and the ally is defeated in combat, applies 【Divine ' \
           "Vein (Ice)】to unit's space and that ally's space after combat for 1 turn."
    expect(sentences(text).first).to include('timing' => 'ally_defeated')
  end

  it 'reads the warps around terrain' do
    text = 'If any space within 2 spaces of unit meets any of the following conditions, unit can move to that space ' \
           "or any space within 2 spaces of that space:\n- There is an ally.\n- There is a Divine Vein effect applied" \
           ".\n- It is defensive terrain.\n- It counts as difficult terrain, excluding impassable terrain."
    expect(effects(text).first).to include('of' => 'space', 'space_with' => %w[ally vein defensive difficult])
  end

  it 'compares the owner of the skill with the foe of a group' do
    text = "For allies within 2 spaces of unit, if this unit's Res ≥ foe's Res+5 at start of combat, reduces damage " \
           "from attacks by 30% during ally's combat."
    expect(sentences(text).first['if']).to include('who' => 'owner', 'other' => 'foe')
  end
end
