# frozen_string_literal: true

require 'spec_helper'

RSpec.describe FehDataBuilder::Statuses do
  subject(:statuses) { described_class.new(assets, [{ 'effects' => FehDataBuilder::Description.parse(text) }]) }

  let(:text) { 'At start of turn, grants "unit can move 1 extra space" to unit for 1 turn.' }
  let(:assets) do
    messages = (0..121).to_h { |number| ["MID_ENHANCE_HELP_#{number}", "Help\n  #{number}"] }
    instance_double(FehDataBuilder::Assets, messages:, menu_messages: {})
  end

  # seen in the sprite sheet
  it 'skips the icons of the grid which are not statuses' do
    names = ['Gravity', 'Air Orders', 'Isolation', 'Bonus Doubler', 'Resonance: Shields', 'Vantage', 'Dosage',
             'Empathy', 'Atk Liberate', 'Inevitable Death', 'Goddess of Fate',]
    expect(statuses.data.values_at(*names).map { |status| status['icon'] })
      .to eq([2, 8, 10, 12, 19, 21, 78, 80, 106, 123, 127])
  end

  it 'gives the text of the game' do
    expect(statuses.data['Sabotage']).to eq('icon' => 53, 'help' => 'Help 48')
  end

  it 'gives the text of the skills when the parser names it' do
    expect(statuses.data['Mobility increased']).to include('icon' => 5, 'text' => 'Unit can move 1 extra space')
  end

  it 'has each status once' do
    numbers = described_class::NUMBERS.values
    expect(numbers.uniq).to eq(numbers)
  end

  context 'with a status without a name' do
    let(:text) { 'At start of turn, grants "foe cannot make a follow-up attack" to unit for 1 turn.' }

    it 'knows its text' do
      expect(statuses.data['Foe cannot make a follow-up attack']).to include('icon' => 24)
    end
  end

  context 'with a new status' do
    let(:text) { 'At start of turn, grants 【Brand New】 to unit for 1 turn.' }

    it 'reports it' do
      statuses.data
      expect(statuses.unknown).to eq(['Brand New'])
    end
  end
end
