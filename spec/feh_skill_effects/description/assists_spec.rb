# frozen_string_literal: true

require 'spec_helper'

RSpec.describe FehSkillEffects::Description::Assists do
  def body(text)
    FehSkillEffects::Description.parse(text)['body'].flatten
  end

  def effects(text)
    body(text).flat_map { |clause| clause['effects'] || [] }
  end

  {
    'Target ally moves to opposite side of unit.' => [{ 'kind' => 'reposition' }],
    'Pushes target ally 2 spaces away.' => [{ 'kind' => 'push', 'spaces' => 2 }],
    "Unit moves 1 space away from target ally. Ally moves to unit's previous space." =>
      [{ 'kind' => 'draw_back' }, { 'kind' => 'follow' }],
  }.each do |text, moves|
    it "reads the move of `#{text}`" do
      expect(effects(text)).to eq(moves.map { |move| { 'type' => 'assist_move', **move } })
    end
  end

  it 'reads a heal with its minimum in the next sentence' do
    heal = effects('Restores HP = 50% of Atk. (Minimum of 8 HP.)').first
    expect(heal).to include('type' => 'heal', 'target' => { 'who' => 'target_ally' }, 'value' => include('min' => 8))
  end

  it 'reads the notes of the skills like Sing' do
    clauses = body('Grants another action to target ally. (Cannot target an ally with Sing or Dance. ' \
                   'This skill treated as Sing or Dance.)')
    expect(clauses.flat_map { |clause| clause['notes'] || [] }).to eq([{ 'type' => 'sing_or_dance' }])
  end

  it 'reads the stats and the quoted statuses given together' do
    grant = effects('Grants Atk/Spd+4 and the following statuses to target ally and allies in cardinal directions of ' \
                    'unit and target (excluding unit): "neutralizes penalties on unit during combat."').first
    expect(grant['items'].map { |item| item['type'] }).to eq(%w[bonus effect])
  end

  it 'reads the areas around both units' do
    text = 'allies within 2 spaces of both unit and target ally or unit and targeting ally after movement'
    expect(FehSkillEffects::Description::Targets.parse(text)).to eq(
      'who' => 'allies', 'within' => 2, 'of' => 'unit_and_target',
    )
  end

  it 'gives a visible bonus when an Assist is used, even without a duration' do
    grant = effects('If a movement Assist skill is used by unit or targets unit, grants Atk/Spd+6 to unit and ' \
                    'target ally.').first
    expect(grant['items'].first['type']).to eq('bonus')
  end
end
