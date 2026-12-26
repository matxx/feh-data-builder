# frozen_string_literal: true

RSpec.describe FehSkillEffects::Description::Styles do
  def body(text)
    FehSkillEffects::Description.parse(text)['body'].flatten
  end

  def style(content, intro: 'Unit can use the following【Style】:')
    body("#{intro}\n――――― Test Style ―――――\n#{content}\n――――――――――").find { |node| node['style'] }
  end

  def effects(content)
    style(content)['body'].flat_map { |sentence| sentence['effects'] || [] }
  end

  def rules(content)
    style(content)['body'].flat_map { |sentence| sentence['rules'] || sentence['rule'] }.compact
  end

  it 'reads the condition of the Style in the words before it' do
    node = style('Unit can attack foes 3 spaces away.', intro: 'If unit transforms, unit can use the following【Style】:')
    expect(node.values_at('style', 'kind', 'if'))
      .to eq(['Test Style', 'Style', { 'type' => 'transforms', 'who' => 'unit' }])
  end

  it 'reads who counterattacks' do
    text = 'Unit suffers a counterattack if any of the following conditions are met: foe is armored with Range = 1, ' \
           "foe can counterattack regardless of unit's range, or foe's Range is the same as the distance between " \
           'unit and foe.'
    expect(effects(text)).to eq([{ 'type' => 'style_counter', 'armored' => 1, 'same_distance' => true }])
  end

  it 'reads what a Style which attacks in an area prevents' do
    text = 'Unit cannot move or attack structures, after-combat movement effects do not occur, and remaining ' \
           'movement granted from Canto is treated as 0.'
    expect(rules(text))
      .to eq(%w[style_no_move style_no_structures no_movement_effects style_no_canto_remaining])
  end

  it 'reads how often it can be used' do
    text = "This Style can be used only when unit's Range = 1, cannot be used on the first turn, and once used, " \
           'cannot be used for two turns.'
    expect([effects(text), rules(text)])
      .to eq([[{ 'type' => 'style_range', 'range' => 1 }], %w[style_not_on_turn_1 style_cooldown_2_turns]])
  end

  it 'keeps the targets of an effect inside the Style' do
    text = 'After combat, deals 20 damage to foe and foes within 2 spaces of that foe and ' \
           'inflicts【Deep Wounds】 on those foes.'
    area = { 'who' => 'foes', 'include' => 'foe', 'within' => 2, 'of' => 'foe' }
    expect(effects(text).map { |effect| effect['target'] }).to eq([area, area])
  end

  it 'gives another action after combat, like the penalties before it' do
    text = 'Inflicts【Gravity】 on foe through their next action and grants another action to unit after combat.'
    expect(style(text)['body'].first['timing']).to eq('after_combat')
  end

  it 'names a weapon without the word damage' do
    text = 'If foe uses dragonstone or beast damage and unit is not adjacent to an ally, unit makes a guaranteed ' \
           'follow-up attack during combat.'
    expect(body(text).first['if']['all'].first['weapons']).to eq(%w[dragonstone beast])
  end
end
