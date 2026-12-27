# frozen_string_literal: true

# phrases of the skills of book 5
RSpec.describe FehSkillEffects::Description do
  def body(text) = described_class.parse(text)['body'].flatten

  def effects(text) = body(text).flat_map { |node| node['effects'] }

  describe '`60% instead of 30%`' do
    let(:cases) do
      text = "Boosts Special damage by 30% of unit's Atk. If in combat against a dragon foe or beast foe, boosts " \
             'Special damage by 60% instead of 30%.'
      body(text).first['variables']['X']['cases']
    end

    it 'gives one percentage, not two which would be rounded apart' do
      expect(cases.map { |one| one['value']['formula'] }).to eq([60, 30])
    end
  end

  it 'reads the limit of a difference in the next sentence' do
    text = "If unit's Spd > foe's Spd, deals damage = 70% of difference between stats. (Maximum bonus of +7 damage. " \
           'Combos with Phantom Spd.)'
    expect(effects(text).first['value']).to include('max' => 7)
  end

  it 'reads the turns of an effect' do
    text = 'At the start of turn 3 and start of turn 4, deals 13 damage to foes within 4 spaces of unit.'
    expect(body(text).first['if']['any'].map { |turn| turn['value'] }).to eq([3, 4])
  end

  it 'reads a stat for each turn' do
    text = 'At start of turns 1 through 5, inflicts Atk/Spd-7 and 【Gravity】 on foe on the enemy team with the ' \
           'lowest specified stat (see below).'
    lowest = body(text).map { |node| node['effects'].first['target']['lowest'] }
    expect(lowest).to eq([['hp'], ['atk'], ['spd'], ['def'], ['res']])
  end

  it 'reads who has the action a Special gives' do
    text = 'If unit initiates combat, after combat, grants another action to ally with the highest HP within 2 ' \
           'spaces (excluding unit) that has already acted. (Once per turn.) (If multiple units meet the conditions, ' \
           'effect will not trigger.) If an ally is granted an additional action this way, inflicts "restricts ' \
           'movement to 1 space" on that ally (and their Pair Up cohort).'
    expect(effects(text).compact.first['target']).to include('highest' => ['hp'], 'only_one' => true, 'acted' => true)
  end

  describe '`once per turn` after two clauses' do
    let(:node) do
      body("At start of combat, if unit's HP ≥ 25%, inflicts Atk/Def-6 on foe during combat, and also, if unit " \
           'initiates combat while transformed, grants another action to unit after combat. (Once per turn.)').first
    end

    it 'does not limit the effects of the combat' do
      expect(node).not_to include('uses')
    end

    it 'limits the action' do
      expect(node['also'].last).to include('uses' => 1, 'uses_per' => 'turn')
    end
  end
end
