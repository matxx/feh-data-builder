# frozen_string_literal: true

require 'spec_helper'

RSpec.describe FehSkillEffects::Compact do
  let(:entries) do
    [%w[SID_1 a], %w[SID_2 a], %w[SID_3 b]].map do |id, text|
      { 'id' => id, 'effects' => { 'body' => [[{ 'text' => text }]], 'glossary' => { 'Guard' => [{ text: 'g' }] } } }
    end
  end

  it 'writes the shared effects and definitions once' do
    expect(described_class.call(entries)).to eq(
      'definitions' => [['Guard', [{ text: 'g' }]]],
      'effects' => %w[a b].map { |text| { 'body' => [[{ 'text' => text }]], 'glossary' => [0] } },
      'skills' => { 'SID_1' => 0, 'SID_2' => 0, 'SID_3' => 1 },
    )
  end

  it 'tells the skills without any effect' do
    compact = described_class.call(entries, %w[SID_4])
    expect(compact['effects'][compact['skills']['SID_4']]).to eq('body' => [])
  end
end
