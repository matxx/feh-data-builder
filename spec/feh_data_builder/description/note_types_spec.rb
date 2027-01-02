# frozen_string_literal: true

RSpec.describe FehDataBuilder::Description::NoteTypes do
  def notes(text)
    described_class.call('notes' => [{ 'type' => 'text', 'text' => text }])['notes']
  end

  def text(text) = { 'type' => 'text', 'text' => text }

  it 'types a note which changes the effect, and keeps its text' do
    expect(notes('excluding area-of-effect Specials'))
      .to eq([{ 'type' => 'excluding_aoe', 'text' => 'excluding area-of-effect Specials' }])
  end

  it 'reads the note of a sentence of its own' do
    expect(notes("Bonus granted to allies even if unit's HP reaches 0.").map { |note| note['type'] })
      .to eq(['even_if_defeated'])
  end

  it 'keeps the other parts of the note together' do
    expect(notes('max 5; rounded down; excluding area-of-effect Specials; X = 20% of Spd. Example: 5'))
      .to eq([text('max 5; rounded down; X = 20% of Spd. Example: 5'),
              { 'type' => 'excluding_aoe', 'text' => 'excluding area-of-effect Specials' },])
  end

  it 'leaves the other notes as they are' do
    other = 'excluding Røkkr area-of-effect Specials; max 5.'
    expect(notes(other)).to eq([text(other)])
  end

  it 'types the notes of the conditions too' do
    parsed = FehDataBuilder::Description.parse(
      "If unit's attack can trigger unit's Special (excluding area-of-effect Specials), deals +5 damage during combat.",
    )
    expect(parsed.to_s).to include('"type" => "excluding_aoe"')
  end
end
