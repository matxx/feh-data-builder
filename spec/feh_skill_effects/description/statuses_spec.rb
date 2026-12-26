# frozen_string_literal: true

RSpec.describe FehSkillEffects::Description::Statuses do
  let(:sentences) do
    text = "Grants【Resonance: Shields】to unit.\n\n【Resonance: Shields】\n" \
           'Grants Def/Res+4 during combat and the following effect for 1 turn: ' \
           "\"During unit's first combat in player phase or enemy phase, foe cannot make a follow-up attack.\""
    FehSkillEffects::Description.parse(text)['glossary']['Resonance: Shields']
  end

  it 'reads the effect which a status quotes' do
    expect(sentences.map { |clause| clause['effects'].first['type'] }).to eq(%w[grant prevent_follow_up])
  end

  it 'reads when this effect works' do
    expect(sentences.last['if']).to eq('type' => 'first_combat_of_turn')
  end
end
