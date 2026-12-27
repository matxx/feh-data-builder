# frozen_string_literal: true

# phrases of the skills of book 9
RSpec.describe FehSkillEffects::Description do
  def body(text) = described_class.parse(text)['body'].flatten

  def effects(text) = body(text).flat_map { |node| node['effects'] }

  let(:area) { { 'who' => 'foes', 'rows' => 3, 'columns' => 3 } }

  it 'keeps the area of `those foes suffer guaranteed follow-up attacks`' do
    clause = body('Inflicts Atk/Res-4 on foes within 3 rows or 3 columns centered on unit and those foes suffer ' \
                  'guaranteed follow-up attacks during combat.').first
    expect(clause).to include('for' => area, 'effects' => include('type' => 'follow_up', 'who' => 'unit'))
  end

  it 'gives several effects to `those foes`' do
    clause = body('Inflicts Spd/Def-5 on foes within 3 rows or 3 columns centered on unit, those foes cannot make a ' \
                  'follow-up attack, and those foes suffer guaranteed follow-up attacks during combat.').first
    expect([clause['for'], clause['effects'].size]).to eq([area, 3])
  end

  it 'reads the lowest value of a bonus' do
    text = "Grants bonus to unit's Def/Res during combat = 3 - number of foes who have already acted (min value of 1)."
    expect(effects(text).first['items'].first['value']).to include('min' => 1)
  end

  it 'does not multiply what is added after a product' do
    formula = FehSkillEffects::Description::Formula.parse('number of foes within 2 spaces of unit, × 5 + 10')
    expect(formula).to match('sum' => [{ 'product' => [include('count'), 5] }, 10])
  end

  it 'reads when Special triggers after a condition' do
    text = "During combat, if unit's HP ≥ 25%, when Special triggers, neutralizes foe's \"reduces damage by X%\" " \
           "effects from foe's non-Special skills."
    expect(body(text).first).to include('timing' => 'special_triggers')
  end

  it 'reads the cooldown before each follow-up attack' do
    text = "Grants Special cooldown count-1 to unit before unit's first attack and before each of unit's follow-up " \
           'attacks during combat.'
    expect(effects(text).map { |node| node['before'] })
      .to eq(["unit's first attack", "each of unit's follow-up attacks"])
  end

  it 'reads the Assist of an ally' do
    text = 'If a Rally or movement Assist skill (like Reposition, Shove, Pivot, etc.) is used by an ally with ' \
           'the【Divine Nectar】effect active (excluding unit), grants another action to that ally (once per turn).'
    condition = { 'type' => 'ally_assist_used', 'kinds' => %w[Rally movement], 'status' => 'Divine Nectar' }
    expect(body(text).first['if']).to include(condition)
  end

  it 'reads Panic after combat' do
    text = 'After combat, if unit attacked, converts bonuses on target and foes within 2 spaces of target into ' \
           'penalties through their next actions.'
    target = { 'who' => 'foes', 'include' => 'target', 'within' => 2, 'of' => 'target' }
    panic = { 'status' => 'Panic', 'type' => 'status' }
    expect(effects(text)).to match([include('items' => [panic], 'target' => target)])
  end

  it 'reads the foes who have yet to act' do
    text = 'If foe initiates combat, after combat, the closest foes within 4 spaces of target who have yet to act ' \
           'have their actions end immediately.'
    expect(effects(text).first).to include('type' => 'end_action', 'target' => include('yet_to_act' => true))
  end

  it 'reads what a defensive Special reduces more' do
    expect(effects('Reduces damage dealt to unit by 5 when Special triggers.'))
      .to eq([{ 'type' => 'special_block', 'value' => 5 }])
  end

  it 'tells that the Special of unit triggers when the foe attacks' do
    text = "At the start of turn 1, if foe's attack can trigger unit's Special, grants Special cooldown count-1."
    expect(body(text).first['if']).to eq('type' => 'can_trigger_special', 'who' => 'unit', 'on' => 'defense')
  end

  it 'reads the second strike of the first attack' do
    text = "Reduces damage from the second strike of foe's first attack by an additional 25% of unit's Def during " \
           'combat.'
    expect(effects(text).first).to include('strikes' => 'second_of_first')
  end

  it 'reads how many times unit acted' do
    text = 'If the number of times unit has acted on the current turn (not counting Canto) ≤ 2, deals +5 damage ' \
           'during combat.'
    expect(body(text).first['if']).to eq('type' => 'times_acted', 'op' => '≤', 'value' => 2)
  end
end
