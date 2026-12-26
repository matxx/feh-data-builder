# frozen_string_literal: true

require 'spec_helper'

RSpec.describe FehSkillEffects::Description::Partners do
  def body(text)
    FehSkillEffects::Description.parse(text)['body'].flatten
  end

  def target(text)
    body(text).first['effects'].first['target']
  end

  {
    'any support partner within 2 spaces of unit' => { 'who' => 'support_partner', 'within' => 2 },
    'unit and any support partner within 3 spaces of unit' =>
      { 'who' => 'support_partner', 'include' => 'unit', 'within' => 3 },
    "any support partner within 2 spaces of unit or, if unit is not on a team with unit's support partner, " \
    'to ally with the highest Def within 2 spaces of unit' =>
      { 'who' => 'partner_or_ally', 'within' => 2, 'otherwise' => { 'highest' => ['def'], 'within' => 2 } },
    'allies with highest Spd on player team at start of battle, excluding unit,' =>
      { 'who' => 'allies', 'highest' => ['spd'], 'at' => 'start_of_battle' },
  }.each do |text, expected|
    it "reads `#{text}`" do
      expect(target("At start of turn, grants Atk/Def+6 to #{text} for 1 turn.")).to eq(expected)
    end
  end

  it 'reads who the certain target ally is in the next sentence' do
    text = 'At start of turn, grants Def+6 to unit and certain target ally for 1 turn. (If support partner is on ' \
           'player team, targets any support partner; otherwise, targets ally with the highest Def at start of ' \
           'battle, excluding unit.)'
    expect(target(text)).to eq('who' => 'partner_or_ally', 'include' => 'unit',
                               'otherwise' => { 'highest' => ['def'], 'at' => 'start_of_battle' },)
  end

  it 'leaves the target as text without this sentence' do
    expect(target('At start of turn, grants Def+6 to certain target ally for 1 turn.')).to include('who' => 'text')
  end

  {
    'unit is within 2 spaces of support partner' => { 'type' => 'near_support', 'within' => 2 },
    "unit is not on a team with unit's support partner" => { 'type' => 'support_on_map', 'negated' => true },
    'there is a support partner with Support Rank of S+ on the map' => { 'type' => 'support_on_map', 'rank' => 'S+' },
    'unit is within 3 spaces of two allies in a support-partner pair' =>
      { 'type' => 'near_support_pair', 'within' => 3 },
  }.each do |text, expected|
    it "reads the condition `#{text}`" do
      expect(body("If #{text}, unit attacks twice during combat.").first['if']).to eq(expected)
    end
  end

  it 'reads the movement to the support partner' do
    warp = body('Unit can move to a space within 2 spaces of support partner or allies with the【Bonded】 effect active.')
    expect(warp.first['effects'].first)
      .to eq('type' => 'warp', 'within' => 2, 'of' => 'support_partner', 'or_status' => 'Bonded')
  end
end
