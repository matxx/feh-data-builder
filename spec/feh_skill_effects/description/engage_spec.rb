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
end
