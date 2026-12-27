# frozen_string_literal: true

RSpec.describe FehSkillEffects::Description::Remainders do
  def sentences(text)
    FehSkillEffects::Description.parse(text)['body'].flatten
  end

  let(:circlet) do
    "If unit's HP > 1, foe would reduce unit's HP to 0, and both following conditions apply, unit survives " \
      "with 1 HP:\n- Unit's or foe's Special is ready, or unit's or foe's Special triggered before or " \
      "during this combat.\n- Unit initiates combat or foe's Range = 2.\n" \
      '(Once per map. Considered a non-Special effect.)'
  end
  let(:wanderer) do
    "Against a foe equipped with this Sacred Seal, grants player's unit one of the following advantages or inflicts " \
      "one of the following disadvantages based on that unit's color:\n- If red or blue, grants advantage: unit " \
      "deals damage = 20% of unit's Atk during combat (excluding area-of-effect Specials).\n- If colorless, inflicts " \
      "extreme disadvantage: foe deals damage = 40% of foe's Atk during combat (excluding area-of-effect Specials)."
  end
  let(:serpent) do
    'Grants the following effects to unit and target ally for 1 turn: from turn 1 on, grants Atk/Spd+X (X = number ' \
      'of turns × 2; max 8); from turn 2 on, enables【Canto (1)】; from turn 3 on, grants【Treachery】; and from turn ' \
      '4 on, grants【Dual Strike】.'
  end

  it 'counts the structures of a team' do
    text = 'If defending in Aether Raids, grants Def/Res+X during combat. (Calculates X based on number of your ' \
           'defensive structures: ≥5 structures grants +4; ≤4 grants +1.)'
    count = sentences(text).first.dig('variables', 'X', 'count')
    expect(count).to eq('who' => 'structures', 'kind' => 'defensive', 'side' => 'own')
  end

  it 'keeps the condition about the foe' do
    text = 'In combat against a colorless dagger foe, unit makes a guaranteed follow-up attack.'
    kinds = sentences(text).first['if']['all'].map { |condition| condition['type'] }
    expect(kinds).to eq(%w[color weapon])
  end

  it 'asks for both conditions of a list, once per map' do
    node = sentences(circlet).first
    expect([node['if']['all'].size, node['uses'], node['uses_per']]).to eq([3, 1, 'map'])
  end

  it 'gives the advantages of a seal to the other unit' do
    node = sentences(wanderer).first
    expect([node['gain']['fighting'], node['skill'].map do |child|
      child['if']['color']
    end,]).to eq(['unit', %w[red blue colorless]])
  end

  it 'gives one more effect on each turn' do
    turns = sentences(serpent).map { |node| node.dig('if', 'value') }
    expect(turns).to eq([nil, 2, 3, 4])
  end

  it 'applies the penalty to the highest stat of each foe' do
    text = "At start of turn, if foes within 3 columns centered on unit have Res ≤ unit's Res-3, inflicts -5 on the " \
           "highest of those foes' Atk/Spd/Def/Res through their next actions. (When calculating highest stat, " \
           'treats Atk as -15. Calculates each stat penalty independently.)'
    expect(sentences(text).first['effects'].first).to include('type' => 'inflict_highest', 'value' => -5,
                                                              'atk_handicap' => 15,)
  end

  it 'reads the foes attacked by unit or by an ally' do
    text = 'If unit or ally initiates combat against a foe within 2 spaces of unit, inflicts Spd/Res-5 ' \
           'on that foe during combat.'
    node = sentences(text).first
    expect([node['for'], node['if']['negated']]).to eq([{ 'who' => 'foes', 'within' => 2 }, true])
  end
end
