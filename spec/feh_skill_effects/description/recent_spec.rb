# frozen_string_literal: true

# phrases of the skills of books 10 and 11
RSpec.describe FehSkillEffects::Description do
  def body(text) = described_class.parse(text)['body'].flatten

  def formula(text) = FehSkillEffects::Description::Formula.parse(text)

  it 'gives the whole sentence to `those foes`' do
    clause = body('Inflicts Atk/Def-5 on foes within 3 rows or 3 columns centered on unit and those foes ' \
                  'cannot make a follow-up attack during combat.').first
    expect(clause['for']).to eq('who' => 'foes', 'rows' => 3, 'columns' => 3)
  end

  it 'reads a list of effects with their own timing' do
    clauses = body('If unit initiates combat, triggers the following: grants Atk+6 to unit during combat; ' \
                   'at start of turn, grants Atk+6 to unit.')
    expect(clauses.map { |clause| clause['timing'] }).to eq([nil, 'start_of_turn'])
  end

  it 'reads a target chosen by its HP' do
    clause = body('At start of turn, grants Atk+6 to allies on map with HP ≥ 50% for 1 turn.').first
    expect(clause['effects'][0]['target']).to include('hp' => { 'op' => '≥', 'value' => 50 })
  end

  it 'joins two conditions with their own `if`' do
    clause = body("If unit initiates combat and if foe's HP ≥ 75%, grants Atk+5 to unit during combat.").first
    expect(clause['if']['all'].map { |node| node['type'] }).to eq(%w[initiates hp_percent])
  end

  it 'reads a list of weapons and moves' do
    clause = body('If foe is beast, cavalry, or flying, grants Atk+5 to unit during combat.').first
    expect(clause['if']['any'].map { |node| node['type'] }).to eq(%w[weapon move move])
  end

  it 'gives a last note to the part after `and also`' do
    clause = body("Unit deals +7 damage during combat, and also, if foe's HP ≥ 75%, unit makes a guaranteed " \
                  'follow-up attack (once per combat).').first
    expect([clause['uses'], clause['also'].first['uses']]).to eq([nil, 1])
  end

  it 'keeps a follow-up in combat when the sentence ends after it' do
    clause = body('Unit makes a guaranteed follow-up attack during combat and restores 7 HP to unit ' \
                  'after combat.').first
    expect(clause['effects'].map { |effect| effect['scope'] || clause['scope'] }).to eq(%w[combat after_combat])
  end

  describe 'variables' do
    it 'lends them to the next sentence' do
      clauses = body("Unit deals +X damage during combat (X = 20% of unit's Spd). " \
                     "Reduces damage from foe's attacks by X during combat.")
      expect(clauses.last['variables']).to eq(clauses.first['variables'])
    end

    it 'reads a limit which depends on a condition' do
      text = "Reduces damage from foe's attacks by X% during combat " \
             "(X = difference between Spd stats × 4; if foe's Range = 2, max 60%; otherwise, max 40%)."
      cases = body(text).first['variables']['X']['cases']
      expect(cases.map { |entry| [entry.key?('if'), entry['value']['max']] }).to eq([[true, 60], [false, 40]])
    end
  end

  describe 'formulas' do
    it 'reads a percentage of a variable' do
      expect(formula('X × 80%')).to include('percent' => 80)
    end

    it 'reads the total of some stats' do
      expect(formula('highest total Atk+Spd bonuses among unit and allies within 2 spaces of unit'))
        .to include('total' => 'bonus', 'stats' => %w[atk spd])
    end
  end

  describe 'Styles' do
    let(:text) do
      "Unit can use the following【Style】:\n――――― Far Style ―――――\nUnit deals +7 damage.\n\n" \
        "Unit cannot move.\n――――――――――\nGrants Atk+5 to unit."
    end

    it 'keeps the paragraphs of a Style inside it' do
      style = body(text).find { |clause| clause.key?('style') }
      expect(style['body'].size).to eq(2)
    end

    it 'does not take what follows' do
      expect(body(text).last['effects'].first['type']).to eq('grant')
    end
  end
end
