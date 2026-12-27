# frozen_string_literal: true

# phrases of the skills of book 4
RSpec.describe FehSkillEffects::Description do
  def body(text) = described_class.parse(text)['body'].flatten

  def effects(text) = body(text).flat_map { |node| node['effects'] }

  def targets(text) = effects(text).map { |effect| effect['target'] }

  it 'reads a bonus or an extra movement' do
    text = 'If a bonus granted by a skill like Rally or Hone and/or 1 extra space of movement granted by a skill ' \
           'like Armor March or Armored Boots is active, grants Atk/Spd/Def/Res+3 to unit during combat.'
    expect(body(text).first['if']['any'].map { |one| one.values_at('type', 'status') })
      .to eq([['rally_bonus_active', nil], ['status_active', 'Mobility increased']])
  end

  it 'reads a foe without "effective against dragons"' do
    text = 'If foe has no skills with "effective against dragons," inflicts Atk-6 on foe during combat.'
    expect(body(text).first['if'])
      .to eq('type' => 'has_effective', 'who' => 'foe', 'against' => 'dragon', 'negated' => true)
  end

  it 'reads the flying units of the team' do
    text = 'If the number of flying units on team ≥ 3 and unit initiates combat, inflicts Atk/Def-4 on foe ' \
           'during combat.'
    count = body(text).first['if']['all'].first
    expect(count).to include('value' => 3, 'formula' => { 'count' => include('move' => 'flying', 'include' => 'unit') })
  end

  it 'reads foes which are alone' do
    text = "At start of odd-numbered turns, if any foe's HP ≤ unit's HP-3 and that foe is not adjacent to another " \
           'foe, inflicts Atk/Spd-4 and 【Guard】on that foe.'
    expect(targets(text)).to all(
      include('who' => 'foes', 'alone' => true, 'filter' => { 'stat' => 'hp', 'op' => '≤', 'plus' => -3 }),
    )
  end

  it 'reads foes with a Penalty in a column' do
    text = 'If【Penalty】is active on any foes within 3 columns centered on unit, inflicts Atk/Def/Res-3 on those ' \
           'foes during combat.'
    expect(targets(text)).to all(include('who' => 'foes', 'columns' => 3, 'status' => 'Penalty'))
  end

  it 'reads a debuff given at the start of the turn or with Play' do
    text = 'At start of turn or when Play is used, inflicts Atk/Spd/Def/Res-4 on closest foe within 4 spaces of ' \
           'unit through their next action.'
    expect(body(text).size).to eq(2)
  end

  it 'counts the allies who have already acted' do
    text = 'If unit initiates combat, grants bonus to Atk/Spd during combat = 1 + number of allies who have already ' \
           'acted × 2 (max value of 7).'
    expect(effects(text).first.to_s).to include('"max" => 7', '"acted" => true')
  end

  it 'reads the turns added to the limit' do
    expect(effects('Grants Turn Limit+1.')).to eq([{ 'type' => 'turn_limit', 'value' => 1 }])
  end
end
