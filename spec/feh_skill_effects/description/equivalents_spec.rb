# frozen_string_literal: true

# phrases of the skills of book 3
RSpec.describe FehSkillEffects::Description do
  def body(text) = described_class.parse(text)['body'].flatten

  def effects(text) = body(text).flat_map { |node| node['effects'] }

  it 'compares the numbers of foes and allies, without the foe in combat' do
    text = 'If the number of foes within 2 spaces (excluding target) ≥ the number of allies within 2 spaces ' \
           '(excluding unit), grants Def/Res+3 to unit during combat.'
    foes = { 'who' => 'foes', 'within' => 2, 'without_target' => true }
    expect(body(text).first['if']['formula']['sum'].first).to eq('count' => foes)
  end

  it 'reads a comparison made again after the other changes of stats' do
    text = "If unit's Spd > foe's Spd at start of combat or during combat, inflicts Atk/Spd/Def-5 on foe during combat."
    expect(body(text).first['if']['any'].map { |one| one['at'] }).to eq(%w[start_of_combat after_stat_changes])
  end

  it 'reads an effect kept for the player' do
    text = "When under player's control, unit gains: \"If unit initiates combat, foe cannot make a follow-up attack.\""
    expect(body(text).first['if']['all'].map { |one| one['type'] }).to eq(%w[player_controlled initiates])
  end

  it 'reads the reset of Special cooldowns' do
    text = 'After combat, if unit attacked, resets Special cooldown of target and foes within 2 spaces of target, ' \
           'and inflicts【Guard】on target and foes within 2 spaces of target.'
    target = { 'who' => 'foes', 'include' => 'target', 'within' => 2, 'of' => 'target' }
    expect(effects(text).first).to eq('type' => 'reset_cooldown', 'target' => target)
  end

  it 'reads a weakness to the tomes of a color' do
    expect(effects('Blue tomes are effective against unit.'))
      .to eq([{ 'type' => 'weakness', 'who' => 'unit', 'weapons' => ['blue tome'] }])
  end

  it 'reads the bonuses of the owner of the skill' do
    text = 'Grants allies within 2 spaces bonus to Atk/Spd/Def/Res during combat = current bonus on each of ' \
           "unit's stats."
    expect(effects(text).first['items'].first['value']['formula']).to eq('each' => 'bonus', 'of' => 'owner')
  end

  it 'reads both units at full HP or both damaged' do
    text = "At start of combat, if both unit's and foe's HP = 100% or if both unit's and foe's HP < 100%, unit makes " \
           'a guaranteed follow-up attack.'
    expect(body(text).first['if']['any'].map { |one| one['all'].map { |hp| hp['op'] } }).to eq([%w[= =], %w[< <]])
  end
end
