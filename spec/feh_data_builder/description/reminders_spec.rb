# frozen_string_literal: true

RSpec.describe FehDataBuilder::Description::Reminders do
  def type(text, **node)
    described_class.call('notes' => [text], **node.transform_keys(&:to_s))['notes'].first['type']
  end

  it 'types an explanation, and keeps its text' do
    parsed = described_class.call('notes' => [{ 'type' => 'text', 'text' => 'rounded down' }])
    expect(parsed['notes']).to eq([{ 'type' => 'reminder', 'text' => 'rounded down' }])
  end

  it 'reads the notes of any case, with or without a full stop' do
    expect(type('Once per turn. Does not stack.')).to eq('reminder')
  end

  it 'leaves a note with a part which is not understood' do
    expect(type('rounded down; except on a Tuesday')).to eq('text')
  end

  it 'reads a limit only when it is set on the amount' do
    limited = { 'value' => { 'max' => 15 } }
    also = [{ 'effects' => [limited] }]
    nodes = [{ effects: [{}, limited] }, { effects: [limited, {}] }, { effects: [{}], also: }]
    expect(nodes.map { |node| type('max 15', **node) }).to eq(%w[reminder text reminder])
  end

  it 'reads the definition of a variable with its limits and its cases' do
    notes = ['X = number of allies × 2; max 6',
             'X = 20% of Spd; if foe has a shield, max 60%; otherwise, max 40%',]
    expect(notes.map { |note| type(note) }).to all(eq('reminder'))
  end

  it 'leaves the notes which have another type' do
    note = { 'type' => 'excluding_aoe', 'text' => 'excluding area-of-effect Specials' }
    expect(described_class.call('notes' => [note])['notes']).to eq([note])
  end

  it 'types the sentences which only explain' do
    rules = ['While unit lives and uses a bow, unit gets 1.5x SP', 'Unit cannot move, use Style, or attack structures']
    expect(rules.map { |text| described_class.call('rule' => 'text', 'text' => text)['rule'] }).to eq(%w[reminder text])
  end

  it 'keeps the definition of a variable in the short description' do
    parsed = FehDataBuilder::Description.parse('Unit deals +X damage during combat (X = number of allies × 2; max 6).')
    expect(FehDataBuilder::Description::Renderer.render(parsed)).to include('number of allies × 2')
  end
end
