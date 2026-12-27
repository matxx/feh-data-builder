# frozen_string_literal: true

# phrases of the skills of book 7
RSpec.describe FehSkillEffects::Description do
  def body(text) = described_class.parse(text)['body'].flatten

  def effects(text) = body(text).flat_map { |node| node['effects'] }

  describe 'tiers' do
    let(:text) do
      "At start of combat, if unit's HP ≥ 25%, the following effects will occur based on the value of unit's Res " \
        "minus foe's Res: if ≥ 1, neutralizes foe's bonuses during combat; if ≥ 10, unit attacks twice during combat."
    end
    let(:hp) { { 'type' => 'hp_percent', 'who' => 'unit', 'op' => '≥', 'value' => 25 } }

    it 'gives each of them the conditions of the whole' do
      expect(body(text).map { |node| node['if']['all'].first }).to eq([hp, hp])
    end

    it 'compares with the number of each' do
      expect(body(text).map { |node| node['if']['all'].last.slice('stat', 'op', 'plus') })
        .to eq([{ 'stat' => 'res', 'op' => '≥', 'plus' => 1 }, { 'stat' => 'res', 'op' => '≥', 'plus' => 10 }])
    end
  end

  describe 'the damage after combat of unit' do
    let(:attacked) { { 'type' => 'attacked', 'who' => 'unit' } }

    it 'needs the HP of the start of combat' do
      text = "At start of combat, if unit's HP ≥ 25%, grants Atk/Def+7, but if unit attacked, deals 5 damage to unit " \
             'after combat.'
      hp = { 'type' => 'hp_percent', 'who' => 'unit', 'op' => '≥', 'value' => 25, 'at' => 'start_of_combat' }
      expect(body(text).last).to include('timing' => 'after_combat', 'if' => { 'all' => [hp, attacked] })
    end

    it 'has no other condition without one' do
      text = 'Grants Atk/Spd/Def/Res+4 during combat, but if unit attacked, deals 4 damage to unit after combat.'
      expect(body(text).last).to include('timing' => 'after_combat', 'if' => attacked)
    end
  end

  it 'reads the kinds of foes of Swift Slice from the smaller difference only' do
    text = "If unit initiates combat against a non-dragon, non-beast infantry foe and unit's Spd ≥ foe's Spd+20, " \
           'grants "effective against all weapon types" to unit during combat. Otherwise, if unit initiates combat ' \
           "and unit's Spd ≥ foe's Spd+5, grants \"effective against all weapon types\" to unit during combat."
    kinds = body(text).map { |node| node['if']['all'].any? { |condition| condition.key?('any') } }
    expect(kinds).to eq([false, true])
  end

  it 'reads the penalties which nothing neutralizes' do
    text = "If no effect neutralizes penalties to foe's Atk, unit makes a guaranteed follow-up attack during combat."
    expect(body(text).first['if']).to include('type' => 'penalties_neutralized', 'negated' => true)
  end

  it 'moves next to an ally with few HP' do
    text = "If an ally's HP ≤ 50%, unit can move to a space within 2 spaces of that ally."
    expect(effects(text).first).to eq('type' => 'warp', 'within' => 2, 'ally_hp' => { 'op' => '≤', 'value' => 50 })
  end

  it 'reads what follows the Special of unit' do
    text = "Reduces damage from foe's next attack by 75%, and unit's next attack deals damage = 20% of unit's Spd. " \
           '(Resets at end of combat.)'
    expect(effects(text).map { |effect| effect.values_at('type', 'after') })
      .to eq([%w[damage_reduction own_special], %w[next_attack_damage own_special]])
  end

  it 'heals the ally with the most damage' do
    text = 'At start of turn, restores 5 HP to ally that has been dealt the most damage. (Excludes unit.)'
    expect(effects(text).first['target']).to eq('who' => 'allies', 'map' => true, 'most_damaged' => true)
  end

  it 'keeps in combat what cannot happen after it' do
    text = "At start of combat, if unit's HP ≥ 25%, restores 7 HP to unit after combat, and also, if unit's Spd > " \
           "foe's Spd, unit attacks twice."
    node = body(text).first
    expect([node, *node['also']].map { |clause| clause['scope'] }).to eq(%w[after_combat combat])
  end
end
