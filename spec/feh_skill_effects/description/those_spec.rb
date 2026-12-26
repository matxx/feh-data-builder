# frozen_string_literal: true

RSpec.describe FehSkillEffects::Description::Those do
  def targets(text)
    clauses = FehSkillEffects::Description.parse(text)['body'].flatten
    clauses.flat_map { |clause| clause['effects'] }.map { |effect| effect['target'] }
  end

  it 'gives `those foes` the target of the effect before' do
    text = 'At start of turn, inflicts Atk-7 on foes within 3 spaces of unit and inflicts【Guard】on those foes.'
    expect(targets(text)).to eq([{ 'who' => 'foes', 'within' => 3 }] * 2)
  end

  it 'does not look before a sentence with a condition' do
    text = "If unit's HP ≥ 25%, inflicts Atk-7 on foes within 3 spaces of unit. Inflicts【Guard】on those foes."
    expect(targets(text).last).to eq('who' => 'those_foes')
  end
end
