# frozen_string_literal: true

# phrases of the skills of book 6
RSpec.describe FehSkillEffects::Description do
  def body(text) = described_class.parse(text)['body'].flatten

  def effects(text) = body(text).flat_map { |node| node['effects'] }

  it 'reads the damage of the first attack' do
    text = "Unit's first attack during combat deals damage = total Atk/Def penalties on foe."
    formula = { 'total' => 'penalty', 'of' => ['foe'], 'stats' => %w[atk def] }
    expect(effects(text).first)
      .to include('type' => 'damage', 'on' => 'first', 'value' => include('formula' => formula))
  end

  describe 'effects by number' do
    let(:text) do
      'Grants effects based on the number of movement types on the current team (excluding unit): If ≥ 1, inflicts ' \
        "Atk-5 on foe during combat. If ≥ 2, reduces damage from foe's first attack during combat by 30%."
    end

    it 'gives one sentence for each' do
      expect(body(text).map { |node| node['if']['value'] }).to eq([1, 2])
    end

    it 'counts the movement types of the allies' do
      formula = { 'move_types' => true, 'among' => { 'who' => 'allies', 'map' => true } }
      expect(body(text).first['if']).to include('type' => 'count_compare', 'formula' => formula)
    end
  end

  it 'compares the stats of the tiers in combat' do
    text = "At start of combat, if unit's HP ≥ 25%, grants Atk+6 to unit during combat and the following effects " \
           "will occur based on the value of unit's Res minus foe's Res: If ≥ 5, foe cannot counterattack."
    expect(body(text).last['if']['all'].last).to include('stat' => 'res', 'plus' => 5, 'at' => 'combat')
  end

  it 'keeps the two conditions after the first one' do
    text = "At start of combat, if unit's HP ≥ 40%, grants Atk+6 to unit during combat, and also, if unit initiates " \
           'combat and has weapon-triangle advantage or if【Penalty】is active on foe, foe cannot counterattack.'
    expect(body(text).first['also'].first['if']['all'].last['any'].size).to eq(2)
  end

  it 'reads the area around the foes with the lowest stat' do
    text = 'At start of turn, inflicts Atk-5 on foes on the enemy team with the lowest Spd and any foes within 2 ' \
           'spaces of those foes.'
    expect(effects(text).first['target']).to eq('who' => 'foes', 'map' => true, 'lowest' => ['spd'], 'splash' => 2)
  end

  it 'reads whether the foe is in a cardinal direction' do
    text = "At start of combat, if unit's HP ≥ 25%, and also, if foe in combat is in a cardinal direction of unit, " \
           'foe cannot counterattack, but otherwise, unit deals +5 damage.'
    conditions = body(text).last['if']['all'].last
    expect(conditions).to eq('type' => 'cardinal', 'who' => 'foe', 'negated' => true)
  end

  it 'reads the turns of a transformation' do
    text = 'At start of turn 2, turn 4, and all later turns, unit transforms.'
    expect(body(text).first['if']['any'].map { |turn| turn['value'] }).to eq([2, 4])
  end

  it 'reads the weapon triangle of a unit counted as green' do
    text = "If foe initiates combat, triggers the following effect when determining weapon triangle:\nif foe is " \
           "counted as blue, unit is counted as green (if number of spaces from unit's space to foe's space ≤ 3, " \
           'this effect triggers in up to 2 combat instances per turn; otherwise, this effect triggers any number of ' \
           'times).'
    expect(effects(text)).to eq([{ 'type' => 'triangle_advantage', 'color' => 'blue' }])
  end
end
