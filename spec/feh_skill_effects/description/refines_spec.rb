# frozen_string_literal: true

RSpec.describe FehSkillEffects::Description::Refines do
  def sentences(text)
    parsed = FehSkillEffects::Description.parse(text)
    expect(parsed.fetch('unknown', {})).to be_empty
    parsed['body'].flatten
  end

  let(:pierce) do
    'Grants Atk/Spd/Def/Res+5 to unit, neutralizes effects that guarantee foe\'s follow-up attacks and effects that ' \
      "prevent unit's follow-up attacks, and if it is unit's first combat initiated by foe or first combat initiated " \
      "by unit that turn, reduces the percentage of foe's non-Special \"reduce damage by X%\" skills by 80% during " \
      'combat, otherwise, by 40% (excluding area-of-effect Specials).'
  end
  let(:club) do
    'If unit is within 3 spaces of an ally, grants Atk/Spd/Def/Res+4 to unit during combat, when unit deals damage ' \
      'to foe during combat, restores 7 HP to unit (triggers even if 0 damage is dealt), reduces damage from ' \
      "foe's first attack by 40% during combat, and unit's next attack deals damage = total damage reduced from " \
      "foe's first attack (by any source, including other skills). Resets at end of combat."
  end

  it 'keeps 5 rows and 3 columns as both limits together' do
    text = 'Grants Atk/Res+4 to allies within 5 rows and 3 columns centered on unit during their combat.'
    target = sentences(text).first['effects'].first['target']
    expect(target).to eq('who' => 'allies', 'rectangle' => { 'rows' => 5, 'columns' => 3 })
  end

  it 'applies one percentage or the other, never both' do
    conditions = sentences(pierce).first['also'].map { |clause| clause['if']['negated'] }
    expect(conditions).to eq([nil, true])
  end

  it 'makes only the healing depend on the damage dealt' do
    clause = sentences(club).first['also'].first
    expect(clause['effects'].map { |effect| effect['type'] }).to eq(['heal'])
  end

  it 'reads one stat or the other' do
    text = "If foe's Def or Res ≥ 35 at start of combat, grants Atk/Spd+5 to unit during combat."
    stats = sentences(text).first['if']['any'].map { |atom| atom['stat'] }
    expect(stats).to eq(%w[def res])
  end

  it 'reads an immunity to every penalty' do
    effect = sentences('Unit cannot be inflicted with any 【Penalty】.').first['effects'].first
    expect(effect).to eq('type' => 'immune', 'statuses' => ['Penalty'], 'target' => { 'who' => 'unit' })
  end
end
