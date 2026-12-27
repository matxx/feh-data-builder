# frozen_string_literal: true

RSpec.describe FehSkillEffects::Description::Uniques do
  def sentences(text)
    FehSkillEffects::Description.parse(text)['body'].flatten
  end

  def effects(text)
    sentences(text).flat_map { |node| node['effects'] }
  end

  def limits(text)
    sentences(text).map { |node| node.values_at('uses', 'uses_per') }
  end

  let(:once_per_map) do
    "(effect only triggers for player's team once per map and does not stack with non-Special effects that allow " \
      "unit to survive with 1 HP if foe's attack would reduce unit's HP to 0; when any other such effect triggers on " \
      'an ally granted this effect, this effect will trigger too)'
  end

  let(:slowed_special) do
    'For unit and allies within 3 rows or 3 columns centered on unit, grants Special cooldown count-Y to ' \
      "unit or ally and inflicts Special cooldown+Y on foe before unit's or ally's first attack during combat " \
      '(if unit or ally has weapon-triangle advantage, Y = 2; otherwise, Y = 1; effects on ' \
      "foe's Special cooldown count trigger only if foe's attack can trigger foe's Special; cannot exceed the " \
      "foe's maximum Special cooldown)."
  end

  it 'reads the highest foes as one sentence for each stat' do
    text = 'At start of turn, if any foes have the highest Atk or Res on the enemy team, inflicts -7 on the ' \
           'corresponding stat of those foes and foes within 2 spaces of those foes through their next actions.'
    expect(effects(text).map { |effect| effect['target'] })
      .to eq([%w[atk], %w[res]].map { |stat| { 'who' => 'foes', 'highest' => stat, 'splash' => 2 } })
  end

  it 'reads a miracle which works once per map' do
    text = 'Grants "if unit\'s HP > 1 and foe would reduce unit\'s HP to 0 during combat, unit survives with 1 HP ' \
           "and after combat, restores 99 HP to unit\" to allies within 3 spaces of unit #{once_per_map}."
    expect(limits(text)).to eq([[1, 'map']])
  end

  it 'gives the HP of a miracle to the ally' do
    text = "For allies within 3 spaces of unit, if ally's HP > 1 and foe would reduce ally's HP to 0 during combat, " \
           'ally survives with 1 HP, and after combat, restores 40 HP and grants Atk/Spd【Great Talent】+10 to ally.'
    expect(sentences(text).first['also'].first['effects'].map { |effect| effect['target']['who'] }).to eq(%w[ally ally])
  end

  it 'does not read the limit of another skill' do
    text = 'Unit deals +7 damage during combat (includes effects such as the "once per combat" from Armored Floe).'
    expect(limits(text)).to eq([[nil, nil]])
  end

  it 'reads the least damage of an attack' do
    text = "For unit's first attack during combat, if damage dealt prior to damage reduction calculation < foe's HP " \
           "- 1, sets damage before damage reduction as foe's HP - 1."
    expect(effects(text)).to eq([{ 'type' => 'minimum_damage', 'foe_hp_minus' => 1, 'on' => 'first' }])
  end

  it 'reads another reduction for consecutive attacks' do
    text = "Reduces damage from foe's attacks by 40%, but if unit receives consecutive attacks, reduces damage from " \
           "foe's second attack onward by 70% during combat."
    expect(effects(text).first).to include('percent' => 40, 'consecutive' => 70)
  end

  it 'reads the foes in line which lose their action' do
    text = "After foes' start-of-turn skills trigger, for the closest foes in cardinal directions of unit, if unit's " \
           "Res ≥ foe's Res+X (X = distance from unit to foe × 3, -5) and【Time's Grip】is not active on foe, that " \
           "foe's action ends immediately and inflicts【Gravity】on that foe."
    expect(effects(text).first['target']).to include('cardinal' => true, 'without' => "Time's Grip")
  end

  it 'reads the defeat of an ally as a moment' do
    text = 'If foe initiates combat against an ally on the map and the ally is defeated in combat, applies 【Divine ' \
           "Vein (Ice)】to unit's space and that ally's space after combat for 1 turn."
    expect(sentences(text).first).to include('timing' => 'ally_defeated')
  end

  it 'reads the warps around terrain' do
    text = 'If any space within 2 spaces of unit meets any of the following conditions, unit can move to that space ' \
           "or any space within 2 spaces of that space:\n- There is an ally.\n- There is a Divine Vein effect applied" \
           ".\n- It is defensive terrain.\n- It counts as difficult terrain, excluding impassable terrain."
    expect(effects(text).first).to include('of' => 'space', 'space_with' => %w[ally vein defensive difficult])
  end

  it 'compares the owner of the skill with the foe of a group' do
    text = "For allies within 2 spaces of unit, if this unit's Res ≥ foe's Res+5 at start of combat, reduces damage " \
           "from attacks by 30% during ally's combat."
    expect(sentences(text).first['if']).to include('who' => 'owner', 'other' => 'foe')
  end

  it 'reads the limit of another action after its sentence' do
    text = 'If unit initiates combat, grants another action to unit after combat. (Once per turn.) When Special ' \
           'triggers, boosts damage by 10.'
    expect(sentences(text)).to match([include('uses' => 1, 'uses_per' => 'turn'), hash_not_including('uses')])
  end

  it 'only limits the other action, not what comes before' do
    text = 'If unit initiates combat, reduces damage from foe\'s first attack during combat by 70%, and also, grants ' \
           'another action to unit after combat. (Will not trigger again for 2 turns after triggering.)'
    expect(sentences(text).map { |sentence| sentence['uses_per'] }).to eq([nil, 'three_turns'])
  end

  it 'reads the end of the damage once in each phase' do
    text = "If unit's HP > 1 and foe would reduce unit's HP to 0, unit survives with 1 HP, and damage dealt by " \
           "unit's attacks and damage from foe's attacks during that combat are reduced to 0 (Røkkr take at least 1 " \
           'damage; once per turn on player phase and enemy phase; does not stack).'
    expect(sentences(text).first).to include('uses_per' => 'phase', 'effects' => [{ 'type' => 'survive' }])
  end

  it 'reads a limit for the whole team' do
    text = 'Once per turn for the entire map, if foe initiates combat and if unit is defeated in combat, grants ' \
           'another action to that foe after combat (this effect has priority over other similar effects).'
    expect(sentences(text).first).to include('uses' => 1, 'uses_per' => 'map_turn', 'scope' => 'after_combat')
  end

  it 'reads the uses of a status' do
    text = 'The effects of 【Share Spoils+】 inflicted on foes once per turn for the entire map can be triggered up ' \
           'to twice per turn for the entire map.'
    expect(effects(text)).to eq([{ 'type' => 'status_uses', 'status' => 'Share Spoils+', 'times' => 2 }])
  end

  it 'reads another action after Canto, twice per turn' do
    text = 'Up to twice per turn, the following effect (A) can be triggered: After Canto (including cases where ' \
           'action is ended due to Canto Control), grants another action to unit, and re-enables Canto (does not ' \
           'trigger when affected by effects of traps in Aether Raids during Canto).'
    expect(sentences(text).first).to include('timing' => 'after_canto', 'uses' => 2, 'uses_per' => 'turn')
  end

  it 'reads a Canto toward an ally' do
    text = 'For allies with Fire Emblem active, when Canto triggers, if ally is within 6 spaces of unit, ally can ' \
           'move to a space within 2 spaces of unit, even if that movement exceeds the Canto distance limit.'
    expect(effects(text).first).to include('type' => 'canto_guidance', 'within' => 2, 'ally_within' => 6)
  end

  it 'reads a Canto without brackets' do
    text = 'Enables Canto (Dist.+1; Max 4). Enables Canto (Dist. +1, Max 4). Enables Canto (2).'
    expect(effects(text).map { |node| node['keyword'] })
      .to eq(['Canto (Dist. +1; Max 4)', 'Canto (Dist. +1; Max 4)', 'Canto (2)'])
  end

  it 'reads the turn when a Canto starts' do
    text = 'On turn 2 onward, enables Canto (1).'
    expect(sentences(text).first['if']).to eq('type' => 'turn', 'op' => '≥', 'value' => 2)
  end

  it 'reads one more condition to transform' do
    text = 'If unit can transform, transformation effects gain "if unit is within 2 spaces of a beast or dragon ' \
           'ally, or if number of adjacent allies other than beast or dragon allies ≤ 2" as a trigger condition (in ' \
           'addition to existing conditions).'
    conditions = [include('kinds' => %w[beast dragon]), include('other_than' => %w[beast dragon])]
    expect(sentences(text)).to match([include('timing' => 'start_of_turn', 'if' => { 'any' => conditions })])
  end

  it 'counts damage for an area-of-effect Special, even after a definition' do
    text = "Unit deals +X damage during combat (X = foe's Atk; max 16; including when dealing damage with a Special " \
           'triggered before combat).'
    expect(effects(text).first).to include('type' => 'damage', 'aoe' => true)
  end

  it 'only slows the Special of a foe which can trigger it' do
    expect(sentences(slowed_special).map do |node|
      node['if']
    end).to eq([nil, { 'type' => 'can_trigger_special', 'who' => 'foe' }])
  end

  it 'does not give another action to an ally with Sing or Dance' do
    text = 'If a Rally or movement Assist skill is used by unit and if target ally has already acted, grants another ' \
           'action to target ally (once per turn; this effect does not trigger if target ally has Sing or Dance).'
    condition = { 'type' => 'assist_equipped', 'who' => 'target_ally', 'negated' => true }
    expect(sentences(text).first['if']['all']).to include(include(condition))
  end
end
