# frozen_string_literal: true

RSpec.describe FehDataBuilder::Description::NoteLimits do
  def body(text) = FehDataBuilder::Description.parse(text)['body'].flatten

  it 'sets the limit before the definition of X on the amount, not on X' do
    sentence = body('Unit deals +X damage during combat (max 15; X = number of allies within 2 spaces × 5).').first
    expect([sentence['effects'].first['value'], sentence['variables']['X']])
      .to match([{ 'expr' => 'X', 'formula' => { 'variable' => 'X' }, 'max' => 15 }, hash_excluding('max')])
  end

  it 'gives to each case of X its own limit' do
    note = 'if unit initiates combat, X = number of allies within 2 spaces × 25; max 75; ' \
           'otherwise, X = number of allies within 2 spaces × 15; max 45'
    variable = body("Unit deals +X damage during combat (#{note}).").first['variables']['X']
    expect([variable['max'], *variable['cases'].map { |entry| entry['value']['max'] }]).to eq([nil, 75, 45])
  end

  it 'reads the value of a case which ends a sentence' do
    sentence = body('Unit deals +X damage during combat. (X = number of allies within 2 spaces; max 3; ' \
                    'if unit initiates combat, value is treated as 3.)').first
    expect(sentence['variables']['X']['cases'].first['value']['formula']).to eq(3)
  end

  it 'reads the maximum bonus of a sentence of its own' do
    text = "If unit's Res > foe's Res, grants bonus to Atk/Spd/Def/Res = 50% of difference between stats. " \
           '(Maximum bonus of +8 to each stat.) Unit transforms (otherwise, unit reverts).'
    expect(body(text).first['effects'].first['items'].first['value']['max']).to eq(8)
  end

  it 'gives the limit of uses to the sentence before, not to the next one' do
    survive, _note, dagger = body("If foe would reduce unit's HP to 0, unit survives with 1 HP. (Once per combat.) " \
                                  'Effect:【Dagger 7】')
    expect([survive['uses_per'], dagger.key?('uses')]).to eq(['combat', false])
  end

  it 'does not limit the other effects of a sentence when only one of them is' do
    first = body('Grants another action to unit and grants Atk+6 to unit for 1 turn. ' \
                 '(Additional action granted once per turn only.)').first
    expect(first).not_to have_key('uses')
  end
end
