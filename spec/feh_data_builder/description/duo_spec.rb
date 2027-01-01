# frozen_string_literal: true

RSpec.describe FehDataBuilder::Description::Duo do
  def body(text)
    FehDataBuilder::Description.parse(text)['body'].flatten
  end

  def targets(text)
    body(text).flat_map { |clause| clause['effects'] }.map { |effect| effect['target'] }
  end

  it 'gives the target of the last effect to the ones before it' do
    text = 'Neutralizes any【Penalty】, restores 30 HP, and grants Atk/Spd+6 to unit and allies ' \
           'within 5 rows and 5 columns centered on unit for 1 turn.'
    expect(targets(text)).to eq([{ 'who' => 'allies', 'include' => 'unit', 'square' => 5 }] * 3)
  end

  it 'reads the lists of effects written after their target' do
    text = "Grants the following effects to unit for 1 turn:\n" \
           '【Desperation】, and "foe cannot make a follow-up attack."'
    items = body(text).first['effects'].first['items']
    expect(items.map { |item| item['status'] || item['effect'] })
      .to eq(['Desperation', 'Foe cannot make a follow-up attack'])
  end

  it 'stops such a list at the end of its sentence' do
    text = 'Grants the following effect to unit for 1 turn: "Foe cannot make a follow-up attack." ' \
           'Grants Special cooldown count-1 to unit.'
    expect(body(text).map { |clause| clause['effects'].first['type'] }).to eq(%w[grant cooldown_count])
  end

  describe 'the one ally who gets another action' do
    let(:text) do
      'Grants another action to a certain target, and if Canto has already been triggered, ' \
        're-enables Canto (if there are allies within 2 spaces of unit who have already acted, ' \
        'targets ally with the highest HP among those allies; otherwise, targets unit; ' \
        'if multiple targets meet the conditions, effect will not trigger).'
    end

    it 'has its Canto back too' do
      one = { 'who' => 'ally', 'highest' => ['hp'], 'only_one' => true, 'within' => 2, 'acted' => true }
      expect(targets(text)).to eq([one.merge('or_unit' => true)] * 2)
    end

    it 'has already acted, even where only the Japanese text says it' do
      text = 'Grants another action, Atk/Spd/Def/Res+3, and the "unit can move to a space adjacent to any ally ' \
             'within 2 spaces" status to adjacent ally with the highest HP for 1 turn.'
      one = { 'who' => 'ally', 'highest' => ['hp'], 'only_one' => true, 'within' => 1, 'acted' => true }
      expect(targets(text)).to eq([one] * 2)
    end
  end

  it 'reads what it needs to be used' do
    text = 'Grants unit another action. ' \
           '(May be used only if unit has already entered combat during the current turn.)'
    expect(body(text).last).to eq('usable_if' => { 'type' => 'entered_combat_this_turn', 'who' => 'unit' })
  end

  it 'reads when it can be used again' do
    text = 'At start of every third turn, if Harmonized Skill has already been used, ' \
           'unit can use Harmonized Skill again.'
    expect(body(text)).to eq([{ 'timing' => 'start_of_every_third_turn', 'if' => { 'type' => 'duo_used' },
                                'effects' => [{ 'type' => 'duo_reset' }], }])
  end
end
