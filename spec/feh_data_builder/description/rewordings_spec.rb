# frozen_string_literal: true

# phrases of the skills of book 8
RSpec.describe FehDataBuilder::Description do
  def body(text) = described_class.parse(text)['body'].flatten

  def effects(text) = body(text).flat_map { |node| node['effects'] }

  let(:stolen) { { 'type' => 'copy_bonuses', 'from' => 'foe_with_most', 'with_stats' => true, 'target' => pair } }
  let(:most) { { 'who' => 'foes', 'map' => true, 'most_bonus_effects' => true } }
  let(:pair) { { 'who' => 'allies', 'include' => 'unit', 'within' => 2 } }
  let(:disabled) do
    %w[disable_defensive_terrain disable_support follow_up_guarantees follow_up_preventions counter_preventions
       disable_priority_change]
  end

  it 'reads the Range of the foe who initiates' do
    text = 'If foe with Range = 2 initiates combat, grants Atk/Def+5 to unit during combat.'
    expect(body(text).first['if']['all']).to eq([{ 'type' => 'initiates', 'who' => 'foe' },
                                                 { 'type' => 'range', 'who' => 'foe', 'range' => 2 },])
  end

  it 'only inflicts stats on the foe in combat when `foes` has no area' do
    text = 'Inflicts Spd/Def-4 on foes, unit deals +15 damage (excluding area-of-effect Specials), and reduces ' \
           "damage from foe's first attack by 7 during combat."
    expect(effects(text).first).to include('type' => 'inflict', 'target' => { 'who' => 'foe' })
  end

  it 'reads a range of turns' do
    text = 'At the start of turns 2 through 5, inflicts Atk/Res-7 on foes in cardinal directions of unit through ' \
           'their next actions.'
    expect(body(text).first['if']['all']).to eq([{ 'type' => 'turn', 'op' => '≥', 'value' => 2 },
                                                 { 'type' => 'turn', 'op' => '≤', 'value' => 5 },])
  end

  it 'heals the allies after their own combat' do
    text = 'Grants Atk/Spd+4 to allies within 2 spaces of unit during combat and restores 7 HP to those allies ' \
           'after their combat.'
    expect(body(text).first).to include('for' => { 'who' => 'allies', 'within' => 2 }, 'scope' => 'after_combat')
  end

  it 'reads the foes who trigger Canto' do
    text = 'If foe within 4 spaces of unit triggers Canto, inflicts 【Canto Control】 on foe.'
    expect(effects(text).first['target']).to eq('who' => 'foes', 'canto_within' => 4)
  end

  it 'reads everything Chaos disables for both units' do
    text = 'Disables the following effects for both unit and target during combat: defensive terrain effects, ' \
           'support effects, guaranteed follow-ups, effects that prevent follow-ups, effects that prevent ' \
           'counterattacks, and effects that change attack priority.'
    expect(effects(text).map { |node| node['what'] || node['type'] }).to eq(disabled)
  end

  it 'takes the statuses and the stat bonuses of the foe with the most statuses' do
    text = 'At start of turn, grants the 【Bonus】 effects active on the foe with the most 【Bonus】 effects active ' \
           '(excluding stat bonuses) to unit and allies within 2 spaces for 1 turn, and neutralizes 【Bonus】 ' \
           'effects active on that foe.'
    expect(effects(text)).to match([include(stolen),
                                    { 'type' => 'neutralize', 'what' => 'bonus_effects', 'target' => most },])
  end

  it 'gives the penalties of unit to the foes' do
    text = 'At start of turn, inflicts 【Penalty】 effects active on unit on closest foes and any foe within 2 ' \
           'spaces of those foes, and neutralizes any 【Penalty】 effects active on unit.'
    expect(effects(text).first).to eq('type' => 'copy_penalties', 'from' => 'unit',
                                      'target' => { 'who' => 'nearest_foes', 'splash' => 2 },)
  end

  it 'protects the actions' do
    text = 'Prevents "after start-of-turn skills trigger, action ends immediately" status effects from being ' \
           'inflicted on unit and allies within 2 spaces of unit.'
    expect(effects(text)).to eq([{ 'type' => 'protect_action', 'target' => pair }])
  end

  it 'reads the condition written after the Special' do
    text = "When Special triggers, reduces damage from foe's attack by 40%. (Special triggers only if unit's Spd ≥ " \
           "foe's Spd-4.)"
    expect(body(text).first).to include('timing' => 'special_triggers', 'if' => include('stat' => 'spd', 'plus' => -4))
  end

  it 'reads the damage given back, with its minimum' do
    text = "Unit's next attack after its Special deals damage = greater of damage reduced by that Special or 40% of " \
           "unit's Res and ignores non-Special reductions."
    share = { 'percent' => 40, 'term' => { 'stat' => 'res', 'of' => 'unit' } }
    expect(effects(text).first['value']['formula']).to eq('greatest' => [{ 'damage_reduced' => 'special' }, share])
  end

  it 'keeps the whole amount after `lesser of ... or`' do
    formula = FehDataBuilder::Description::Formula.parse("lesser of 50% of unit's max HP or number of foes within " \
                                                         '2 spaces of unit × 5, + 10')
    expect(formula['least'].last).to match('sum' => [{ 'product' => [include('count'), 5] }, 10])
  end
end
