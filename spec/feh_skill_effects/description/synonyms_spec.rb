# frozen_string_literal: true

# phrases of the skills of books 1 and 2
RSpec.describe FehSkillEffects::Description do
  def body(text) = described_class.parse(text)['body'].flatten

  def effects(text) = body(text).flat_map { |node| node['effects'] }

  def target(text) = effects(text).first['target']

  it 'reads bonuses converted for the next action as Panic' do
    text = 'After combat, if unit attacked, converts bonuses on foe into penalties through its next action.'
    expect(effects(text).first['items']).to eq([{ 'status' => 'Panic', 'type' => 'status' }])
  end

  it 'keeps bonuses really converted' do
    text = 'At start of turn, converts bonuses on closest foes into penalties.'
    expect(effects(text).first['type']).to eq('bonuses_to_penalties')
  end

  it 'reads Cancel Affinity' do
    text = 'If unit has weapon-triangle disadvantage, reverses weapon-triangle advantage granted by foe\'s skills.'
    expect(effects(text)).to eq([{ 'type' => 'cancel_affinity', 'who' => 'foe', 'reverse' => true }])
  end

  it 'reads the foes with the lowest stat, without the ones around' do
    text = 'At start of turn, inflicts Atk/Def-5 on foe on the enemy team with the lowest Res through its next action.'
    expect(target(text)).to eq('who' => 'foes', 'map' => true, 'lowest' => ['res'])
  end

  it 'reads the foes around those with the lowest stat' do
    text = 'At start of turn, inflicts Atk/Def-7 on foes on the enemy team with the lowest Res and any foe within 2 ' \
           'spaces of those foes through their next actions.'
    expect(target(text)).to include('lowest' => ['res'], 'splash' => 2)
  end

  it 'reads the limit on movement types' do
    text = "All effects granted only if the number of that unit or ally's movement type on the current team is ≤ 2."
    expect(body(text)).to eq([{ 'rule' => 'movement_type_limit' }])
  end

  it 'reads a foe without a bonus' do
    text = 'If foe initiates combat or if a bonus granted by a skill like Rally or Hone is not active on foe, grants ' \
           'Atk/Spd/Def/Res+4 to unit during combat.'
    expect(body(text).first['if']['any'].last).to include('type' => 'rally_bonus_active', 'negated' => true)
  end

  it 'reads the damage dealt by unit to itself after attacking twice' do
    text = "If unit's HP = 100% at start of combat and unit initiates combat, unit attacks twice, but deals 1 damage " \
           'to unit after combat.'
    expect(body(text).map { |node| node['effects'].first['type'] }).to eq(%w[attacks_twice fixed_damage])
  end

  it 'reads the weapons of the adjacent allies' do
    text = 'At start of turn, if adjacent allies use sword, axe, lance, dragonstone, or beast damage, grants Atk+6 ' \
           'to those allies for 1 turn.'
    expect(target(text)).to eq('who' => 'allies', 'within' => 1, 'weapons' => %w[sword axe lance dragon beast])
  end

  it 'reads the bonuses of some foes' do
    text = "Neutralizes cavalry and flying foes' bonuses during combat."
    expect(body(text).first['if']['any'].map { |one| one['move'] }).to eq(%w[cavalry flying])
  end

  it 'reads the first attack of a magic foe' do
    text = "Reduces damage from magic foe's first attack by 50%."
    expect(body(text).first).to include('if' => { 'type' => 'weapon', 'who' => 'foe', 'weapons' => ['magic'] })
  end

  it 'reads a restriction given after combat' do
    text = 'If unit initiates combat, inflicts status on foe restricting movement to 1 space through its next action.'
    expect(body(text).first).to include('timing' => 'after_combat')
  end
end
