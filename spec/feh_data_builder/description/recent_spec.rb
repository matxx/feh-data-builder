# frozen_string_literal: true

# phrases of the skills of books 10 and 11
RSpec.describe FehDataBuilder::Description do
  def body(text) = described_class.parse(text)['body'].flatten

  def formula(text) = FehDataBuilder::Description::Formula.parse(text)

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

  describe 'Divine Veins around the closest foes with the lowest Def' do
    let(:clause) do
      body('At start of turn (except for in Pawns of Loki) and at start of enemy phase (except for in Summoner Duels ' \
           'and Pawns of Loki), if there are no Divine Vein ice effects (such as Ice or Icicle) currently applied by ' \
           'unit or allies, applies【Divine Vein (Ice)】to spaces 2 spaces away from foes with the lowest Def among ' \
           'foes closest to unit for 1 turn (excludes spaces occupied by a foe, destructible terrain other than ' \
           'Divine Vein, and warp spaces in Rival Domains) and applies【Divine Vein (Water)】to spaces of foes with ' \
           'the lowest Def among foes closest to unit and to spaces within 2 spaces of those foes for 1 turn ' \
           '(excluding spaces that have had【Divine Vein (Ice)】applied by this effect).').first
    end

    it 'reads when they are applied' do
      expect(clause.values_at('timing', 'if'))
        .to eq(['start_of_phase', { 'type' => 'no_vein', 'veins' => %w[Ice Icicle] }])
    end

    it 'reads the area of each vein' do
      expect(clause['effects'].map { |effect| [effect['vein'], effect['area']] })
        .to eq([['Ice', { 'of' => 'nearest_foes', 'lowest' => 'def', 'at' => 2 }],
                ['Water', { 'of' => 'nearest_foes', 'lowest' => 'def', 'within' => 2 }],])
    end

    it 'reads the spaces left out by each vein' do
      expect(clause['effects'].map { |effect| effect.slice('exclude', 'exclude_vein') })
        .to eq([{ 'exclude' => %w[foes destructible warp_spaces] }, { 'exclude_vein' => 'Ice' }])
    end
  end

  it 'reads the passive stats after the effect of a beast weapon' do
    clauses = body("Effect:【Beast (Armored)】\nGrants HP+7.\nAccelerates Special trigger (cooldown count-1).")
    expect(clauses.map { |clause| clause['effects'].first })
      .to eq([{ 'type' => 'keyword', 'keyword' => 'Beast (Armored)' },
              { 'type' => 'stats', 'stats' => ['hp'], 'value' => 7 },
              { 'type' => 'special_cooldown', 'value' => -1 },])
  end

  it 'reads the first combat of a phase after another condition' do
    clause = body("If unit is not adjacent to an ally, or if it is unit's first combat in player phase or enemy " \
                  'phase, unit deals +15 damage during combat.').first
    expect(clause['if']).to eq('any' => [{ 'type' => 'near_ally', 'who' => 'unit', 'within' => 1, 'negated' => true },
                                         { 'type' => 'first_combat_of_turn' },])
  end

  it 'reads a phase as the combats of its team' do
    clause = body('If unit has already acted at least once on the current turn, or during enemy phase (except for in ' \
                  'Summoner Duels and Pawns of Loki), grants Atk/Spd/Def/Res+4 to allies within 3 rows or 3 columns ' \
                  'centered on unit during combat.').first
    expect(clause['if']).to include('any' => [{ 'type' => 'acted_this_turn', 'who' => 'unit' },
                                              { 'type' => 'initiates', 'who' => 'foe' },])
  end

  describe 'the protection of the units with Savior' do
    let(:parsed) do
      described_class.parse(
        'If foe initiates combat against unit or against an ally on the map who is equipped with a skill that can ' \
        "trigger the Savior effect or has been granted the Savior effect, reduces damage from foe's follow-up " \
        "attack to a maximum of 1 during combat (only twice per turn for player's whole team; this effect is " \
        'counted as having triggered even if foe does not perform a follow-up attack during combat).',
      )
    end
    let(:clause) { parsed['body'].flatten.first }

    it 'is for whoever is attacked' do
      expect(clause.values_at('for', 'if'))
        .to eq([{ 'who' => 'allies', 'include' => 'unit', 'map' => true,
                  'savior_skill' => true, 'savior_status' => true, },
                { 'type' => 'initiates', 'who' => 'foe' },])
    end

    it 'keeps the maximum of the follow-up' do
      expect(clause['effects']).to eq([{ 'type' => 'damage_cap', 'value' => 1, 'on' => 'follow_up' }])
    end

    it 'is limited for the whole team' do
      expect(clause).to include('uses' => 2, 'uses_per' => 'map_turn')
    end

    it 'shows the Savior skill and the Savior effect, for the allies only' do
      expect(FehDataBuilder::Description::Renderer.render(parsed).lines.first)
        .to include('for {unit}, and {allies} on map with a Savior skill or [Savior]:')
    end
  end

  it 'reads the highest Great Talent of the allies' do
    clause = body("Grants Special cooldown count-Y to unit before unit's first attack during combat (Y = 25% of the " \
                  'maximum Res【Great Talent】among allies on the map, rounded down; max 3).').first
    talent = { 'great_talent' => ['res'], 'among' => { 'who' => 'allies', 'map' => true } }
    expect(clause.dig('variables', 'Y', 'cases', 0, 'value', 'formula')).to eq('percent' => 25, 'term' => talent)
  end
end
