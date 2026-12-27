# frozen_string_literal: true

RSpec.describe FehSkillEffects::Description::Raids do
  def sentences(text)
    FehSkillEffects::Description.parse(text)['body'].flatten
  end

  def fence(season)
    "If defending in Aether Raids#{season}, after combat for unit or allies on the map, destroys foe's Safety Fence " \
      '(O) structure (triggers even if unit or ally is defeated in combat).'
  end

  let(:disarm) do
    'While attacking in Aether Raids, if unit ends movement on a space with a Bolt Trap or a Heavy Trap, cancels ' \
      "trap's effect; if unit ends movement on a space with a Hex Trap, reduces trap's trigger condition by 10 HP " \
      '(stacks with similar skills).'
  end
  let(:future) do
    "After foes' start-of-turn skills trigger, for the closest foes in cardinal directions of unit, if unit's Res ≥ " \
      "foe's Res+X (X = distance from unit to foe × 3, -5) and【Time's Grip】is not active on foe, or if it is turns 1 " \
      "through 3 and unit is defending in Aether Raids during Anima season, foe's action ends immediately and " \
      "inflicts【Time's Grip】and【Gravity】on foe."
  end

  it 'destroys a structure after any combat of the team, in some seasons' do
    node = sentences(fence(' during Dark or Chaos season')).first
    expect([node['timing'], node['if']['seasons']]).to eq(['after_team_combat', %w[Dark Chaos]])
  end

  it 'destroys a structure in any season' do
    expect(sentences(fence('')).first['if']).to eq('type' => 'aether_raids_defense')
  end

  it 'disarms the traps' do
    effects = sentences(disarm).flat_map { |node| node['effects'] }
    expect(effects).to eq([{ 'type' => 'disarm_trap', 'traps' => %w[Bolt Heavy] },
                           { 'type' => 'reduce_trap_condition', 'trap' => 'Hex', 'hp' => 10, 'stacks' => true },])
  end

  it 'reads the highest level of a trap' do
    text = 'While attacking in Aether Raids, if unit ends movement on a space with a Bolt Trap or a Heavy Trap and ' \
           "that trap's level ≤ 3, cancels trap's effect."
    expect(sentences(text).first['effects'].first['max_level']).to eq(3)
  end

  it 'asks for a trap, not for the defense' do
    text = 'If unit is within 2 spaces of a trap in Aether Raids, allies on the map can move to a space within 2 ' \
           'spaces of unit ("trap in Aether Raids" includes any trap—triggered, disarmed, false, or otherwise).'
    expect(sentences(text).first['if']).to eq('type' => 'near_trap', 'who' => 'unit', 'within' => 2)
  end

  it 'has a second case for the first turns of the defense' do
    kinds = sentences(future).map { |node| node['if']&.fetch('all')&.map { |condition| condition['type'] } }
    expect(kinds).to eq([nil, %w[turn aether_raids_defense]])
  end

  it 'also raises the bonuses on the first turn of the raiders' do
    text = 'If unit or allies within 2 spaces of unit have bonuses to Atk/Spd/Def/Res after start-of-turn skills ' \
           'trigger, or, if defending in Aether Raids, after start-of-turn skills trigger at the start of turn 1 of ' \
           'enemy phase, grants an additional +3 to each corresponding stat for unit and those allies for 1 turn ' \
           '(calculates each stat bonus independently; max 10).'
    expect(sentences(text).first['timing']).to eq('after_start_of_turn_or_raid_defense')
  end

  it 'does not trigger on defense' do
    text = 'If not defending in Aether Raids, at the start of enemy phase, if there is only one ally (excluding ' \
           'unit) with the highest Def among allies closest to foes, grants【Foresight Snare】to that ally for 1 turn.'
    expect(sentences(text).first['if']).to eq('type' => 'aether_raids_defense', 'negated' => true)
  end

  it 'limits a miracle to once per map' do
    text = "When Special triggers, if unit's HP > 1 and foe would reduce unit's HP to 0, unit survives with 1 HP. " \
           "After combat, if unit's Special triggered, restores 99 HP. (Once per map.)"
    expect(sentences(text).first).to include('uses' => 1, 'uses_per' => 'map')
  end

  it 'heals the allies after their combat' do
    node = sentences('Restores 7 HP to allies within 3 spaces of unit after their combat.').first
    expect([node['for'], node['scope']]).to eq([{ 'who' => 'allies', 'within' => 3 }, 'after_combat'])
  end
end
