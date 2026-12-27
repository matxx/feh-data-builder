# frozen_string_literal: true

require 'spec_helper'

RSpec.describe FehSkillEffects::Description::Engage do
  def body(text)
    FehSkillEffects::Description.parse(text)['body'].flatten
  end

  it 'reads the reduction of the Special damage' do
    clause = body('If unit triggers the "unit attacks twice" effect, reduces Special damage by 8.').first
    expect(clause['effects']).to eq([{ 'type' => 'damage', 'value' => -8, 'timing' => 'special_triggers' }])
  end

  it 'reads a limit before the multiplication' do
    text = 'Boosts Special damage by number of spaces from start position to end position ' \
           'of whoever initiated combat (max 4) × 2.'
    expect(body(text).first['effects'].first['value'])
      .to include('formula' => { 'product' => [{ 'spaces_moved' => 'initiator' }, 2] }, 'max' => 8)
  end

  it 'splits Canto (X) by Range' do
    clauses = body("Enables【Canto (X)】. If unit's Range = 1, X = 3; otherwise, X = 2.")
    expect(clauses.map { |clause| [clause['if']['range'], clause['effects'].first['keyword']] })
      .to eq([[1, 'Canto (3)'], [2, 'Canto (2)']])
  end

  it 'reads the notes which are conditions' do
    clause = body('If unit initiates combat, grants another action to unit after combat ' \
                  "(once per turn; triggers only when unit's Range = 1).").first
    expect(clause).to include('uses' => 1, 'uses_per' => 'turn',
                              'only_if' => { 'type' => 'range', 'who' => 'unit', 'range' => 1 },)
  end

  it 'counts the combats against a near foe apart from the others' do
    text = "If it is unit's first or second combat this turn initiated by foe where the number of spaces from unit's " \
           "space to foe's space ≤ 3, reduces damage from foe's attacks by 5 during combat."
    condition = { 'type' => 'first_combat_of_turn', 'count' => 2, 'within' => 3 }
    expect(FehSkillEffects::Description.parse(text)['body'].flatten.first['if']['all']).to include(include(condition))
  end

  describe 'Emblem Micaiah' do
    let(:sentences) do
      FehSkillEffects::Description.parse(<<~TEXT.tr("\n", ' '))['body'].flatten
        If a Rally or movement Assist skill is used by unit, restores 20 HP to target ally and neutralizes any【Penalty】on
        that ally, and grants another action to unit and inflicts【Isolation】on unit and Pair Up cohort through their next
        action ("grants another action" effect and onward is once per turn; if another effect that grants additional
        action to unit has been triggered at the same time, this effect is also considered to have been triggered).
      TEXT
    end

    it 'heals every time' do
      expect(sentences.first).not_to include('uses')
    end

    it 'acts again once per turn' do
      expect(sentences.last).to include('uses' => 1, 'uses_per' => 'turn')
    end
  end

  describe 'Emblem Leif' do
    let(:sentences) do
      FehSkillEffects::Description.parse(<<~TEXT.tr("\n", ' '))['body'].flatten
        If foe initiates combat, triggers the following effects when determining weapon triangle: if foe is counted as red
        and unit is green, unit is counted as blue (if number of spaces from unit's space to foe's space ≤ 3, this effect
        triggers in up to 1 combat instance per turn; otherwise, this effect triggers any number of times. Does not affect
        skill effects that trigger based on attribute, such as "if in combat against a red foe").
      TEXT
    end

    it 'changes the color of unit against another one' do
      effect = { 'type' => 'triangle_color', 'who' => 'unit', 'color' => 'blue', 'of' => 'green', 'against' => 'red' }
      expect(sentences.map { |node| node['effects'] }).to all(eq([effect]))
    end

    it 'has a limit against the near foes only' do
      expect(sentences.map { |node| node['uses_per'] }).to eq([nil, 'turn'])
    end
  end
end
