# frozen_string_literal: true

RSpec.describe FehSkillEffects::Description do
  def sentence(text)
    described_class.parse(text)['body'].first.first
  end

  def effects(text)
    sentence(text)['effects']
  end

  it 'keeps every paragraph of a definition' do
    parsed = described_class.parse("Grants【Radiant Hero】to unit.\n\n【Radiant Hero】\nUnit can counterattack " \
                                   "regardless of foe's range.\n\nGrants Atk+5 to unit during combat.")
    expect(parsed['glossary']['Radiant Hero'].size).to eq(2)
  end

  describe 'segmentation' do
    subject(:parsed) do
      described_class.parse("$aIf unit initiates combat,\ngrants Atk+6 to unit during combat.\n\n" \
                            "【Discord】\nInflicts Atk-2 on unit.")
    end

    it('joins the wrapped lines') { expect(parsed['body'].flatten.size).to eq(1) }
    it('splits the glossary') { expect(parsed['glossary'].keys).to eq(['Discord']) }
  end

  describe 'a conditional stat bonus' do
    subject(:node) { sentence('If unit initiates combat, grants Atk+6 to unit during combat.') }

    it('reads the condition') { expect(node['if']).to eq('type' => 'initiates', 'who' => 'unit') }
    it('reads the scope') { expect(node['scope']).to eq('combat') }

    it 'reads the bonus' do
      expect(node['effects']).to eq([{ 'type' => 'grant',
                                       'items' => [{ 'type' => 'stat_change', 'stats' => ['atk'], 'value' => 6 }],
                                       'target' => { 'who' => 'unit' }, }])
    end
  end

  it 'lends the subject of the first condition to the next ones' do
    node = sentence('If unit initiates combat or is within 2 spaces of an ally, grants Atk+5 to unit during combat.')
    expect(node['if']).to eq('any' => [{ 'type' => 'initiates', 'who' => 'unit' },
                                       { 'type' => 'near_ally', 'who' => 'unit', 'within' => 2 },])
  end

  it 'keeps the words of a condition that holds "or"' do
    node = sentence('If unit is adjacent to only beast or dragon allies or if unit is not adjacent to any ally, ' \
                    'unit transforms.')
    expect(node['if']['any'].map { |part| part['type'] }).to eq(%w[only_beast_dragon_adjacent near_ally])
  end

  it 'gives a scope ending a part of the list to the parts before it' do
    node = sentence("At start of combat, if unit's HP ≥ 25%, grants Atk+6 to unit and inflicts Atk-6 on foe during " \
                    "combat, neutralizes effects that guarantee foe's follow-up attacks.")
    expect(node['effects'].map { |effect| effect['scope'] }).to eq(['combat', 'combat', nil])
  end

  it 'keeps the in-combat check of a condition' do
    node = sentence("If unit's Spd ≥ foe's Spd-7 during combat, foe cannot counterattack.")
    expect(node['if']).to include('type' => 'stat_compare', 'at' => 'combat')
  end

  describe 'the sentences of Specials' do
    def effect(text)
      sentence(text)['effects'].first
    end

    it('reads a defense ignored') do
      expect(effect("Treats foe's Def/Res as if reduced by 30% during combat."))
        .to eq('type' => 'special_defense_percent', 'percent' => 30)
    end

    it('reads a damage boost') do
      expect(effect('Boosts damage dealt by 50%.')).to eq('type' => 'special_damage_percent', 'percent' => 50)
    end

    it('reads a drain') do
      expect(effect('Restores HP = 30% of damage dealt.')).to eq('type' => 'special_drain', 'percent' => 30)
    end

    it 'reads an area-of-effect Special' do
      node = sentence("If unit's Special is ready, before combat this unit initiates, foes in an area near target " \
                      "take damage equal to 1.5 × (unit's Atk minus foe's Def or Res).")
      expect(node).to include('timing' => 'before_combat',
                              'effects' => [{ 'type' => 'special_aoe', 'percent' => 150 }],)
    end

    it 'reads an area-of-effect Special without a condition' do
      node = sentence('Before combat this unit initiates, foes in a wide area around target take damage equal to ' \
                      "0.8 x (unit's Atk minus foe's Def or Res).")
      expect(node).to include('timing' => 'before_combat',
                              'effects' => [{ 'type' => 'special_aoe', 'percent' => 80 }],)
    end

    it 'reads a condition checked when Special triggers' do
      node = sentence("If unit's HP ≥ 70% when Special triggers, boosts Special damage by 60% of foe's Res.")
      expect(node['if']).to include('type' => 'hp_percent', 'at' => 'special_triggers')
      expect(node['effects'].first).to include('type' => 'damage', 'timing' => 'special_triggers')
    end

    it 'reads a damage boost by a stat as damage when Special triggers' do
      expect(effect("Boosts damage by 40% of unit's Spd.")).to include('type' => 'damage',
                                                                       'timing' => 'special_triggers',)
    end
  end

  it 'reads a status definition with its scope and its duration' do
    node = sentence('Inflicts Atk/Spd/Def/Res-X on unit during combat (X = 2 + number of allies within 2 spaces of ' \
                    'unit; max 5) through its next action.')
    expect([node['scope'], node['effects'].first['duration']]).to eq(%w[combat next_action])
  end

  it 'reads a condition on a Penalty or a stat threshold' do
    node = sentence("If foe's Atk ≥ 50 or if【Penalty】is active on foe, grants Atk+5 to unit during combat.")
    expect(node['if']['any'].map { |part| part['type'] }).to eq(%w[stat_threshold status_active])
  end

  describe 'the type of the stat items' do
    def item_types(text)
      sentence(text)['effects'].first['items'].map { |item| item['type'] }
    end

    it('reads the stats of a passive') {
      expect(item_types('Grants HP+3, Spd/Def+1.')).to eq(%w[permanent_stats permanent_stats])
    }

    it 'reads the stats of a weapon written on unit' do
      effects = sentence('Grants Def+5 and inflicts Spd-8 on unit.')['effects']
      expect(effects.last['items'].map { |item| item['type'] }).to eq(%w[permanent_stats])
    end

    it 'reads a stat of a sentence with other effects as an in-combat change' do
      expect(item_types('Inflicts Spd/Def-4 on foe and deals damage during combat = 20% of the greater of ' \
                        "unit's Spd or Def.")).to eq(%w[stat_change])
    end

    it 'reads a visible bonus' do
      expect(item_types('At start of turn, grants Atk+6 to allies within 2 spaces of unit for 1 turn.'))
        .to eq(%w[bonus])
    end

    it 'reads an in-combat change without scope in a conditional sentence' do
      expect(item_types('If unit is within 2 spaces of support partner, inflicts Atk/Spd-6 on foe and grants ' \
                        'Special cooldown charge +1 to unit per attack during combat.'))
        .to eq(%w[stat_change])
    end
  end

  it 'reads the stats of a combat sentence as a grant to unit' do
    expect(sentence('Grants Atk/Spd/Def/Res+4 during combat.')['effects'])
      .to eq([{ 'type' => 'grant', 'target' => { 'who' => 'unit' },
                'items' => [{ 'type' => 'stat_change', 'stats' => %w[atk spd def res], 'value' => 4 }], }])
  end

  describe 'a list of statuses on an area' do
    subject(:node) do
      sentence('At start of player phase or enemy phase, inflicts Spd/Def-7,【Discord】, and Deep Wounds on ' \
               'foes that are within 2 spaces of another foe through their next actions.')
    end

    it('reads the timing') { expect(node['timing']).to eq('start_of_phase') }
    it('reads the scope') { expect(node['scope']).to eq('next_action') }

    it 'reads the items' do
      expect(node['effects'].first['items'])
        .to eq([{ 'type' => 'penalty', 'stats' => %w[spd def], 'value' => -7 },
                { 'type' => 'status', 'status' => 'Discord' }, { 'type' => 'status', 'status' => 'Deep Wounds' },])
    end

    it 'reads the target' do
      expect(node['effects'].first['target']).to eq('who' => 'foes', 'within' => 2, 'of' => 'another_foe')
    end
  end

  it 'keeps the cooldown of "Accelerates Special trigger"' do
    expect(sentence('Accelerates Special trigger (cooldown count-1).')['effects'])
      .to eq([{ 'type' => 'special_cooldown', 'value' => -1 }])
  end

  it 'reads a formula and its maximum' do
    node = sentence("If foe's HP ≥ 75% at start of combat, grants bonus to unit's Atk/Spd = " \
                    'number of foes within 2 spaces of unit × 3, + 5 (max 14) during combat.')
    expect(node['effects'].first['items'].first['value'])
      .to eq('expr' => 'number of foes within 2 spaces of unit × 3, + 5', 'max' => 14,
             'formula' => { 'sum' => [{ 'product' => [{ 'count' => { 'who' => 'foes', 'within' => 2 } }, 3] }, 5] },)
  end

  describe FehSkillEffects::Description::Formula do
    unit = { 'stat' => 'hp', 'of' => 'unit', 'at' => 'start_of_combat' }
    current = { 'stat' => 'hp', 'of' => 'unit', 'at' => 'current' }
    {
      'unit\'s HP at start of combat - current HP, × 2' =>
        { 'product' => [{ 'sum' => [unit, { 'product' => [current, -1] }] }, 2] },
      '12 - foe\'s max Special cooldown count value × 2' =>
        { 'sum' => [12, { 'product' => [{ 'max_cooldown' => 'foe' }, 2, -1] }] },
      'number of【Bonus】effects active on unit and【Penalty】effects active on foe, excluding stat bonuses and stat ' \
      'penalties, × 2, + 5' =>
        { 'sum' => [{ 'product' => [{ 'sum' => [{ 'statuses' => 'bonus', 'of' => ['unit'] },
                                                { 'statuses' => 'penalty', 'of' => ['foe'] },] }, 2,] }, 5,] },
      '20% of the greater of unit\'s Spd or Def' =>
        { 'percent' => 20, 'term' => { 'greatest' => [{ 'stat' => 'spd', 'of' => 'unit' },
                                                      { 'stat' => 'def', 'of' => 'unit' },] }, },
      '5 + any current penalty on each of those stats' => { 'sum' => [5, { 'each' => 'penalty', 'of' => 'changed' }] },
      'highest penalty on each stat between target and foes within 2 spaces of target' =>
        { 'each' => 'penalty', 'among' => { 'who' => 'foes', 'include' => 'target', 'within' => 2, 'of' => 'target' } },
      'number of foes within 3 spaces of target, including target' =>
        { 'count' => { 'who' => 'foes', 'within' => 3, 'of' => 'target', 'include' => 'target' } },
      'number of songs × 2' => nil,
    }.each do |text, formula|
      it("reads #{text}") { expect(described_class.parse(text)).to eq(formula) }
    end
  end

  it 'joins a word cut at its hyphen, and reads a percentage by a formula' do
    node = sentence("If unit's Spd > foe's Spd, reduces damage from foe's first attack by percentage = 50 - unit's " \
                    "current Special cooldown\ncount value × 10 (max 40%) during combat.")
    expect(node['effects'].first['percent']).to include('max' => 40, 'formula' => Hash)
    expect(sentence("Grants weapon-\ntriangle advantage against colorless foes.")['effects'].first['type'])
      .to eq('triangle_advantage')
  end

  describe 'the attacks a reduction applies to' do
    {
      "foe's first attack during combat and from area-of-effect Specials (excluding Røkkr area-of-effect Specials)" =>
        { 'strikes' => 'first', 'aoe' => true },
      "area-of-effect Specials (excluding Røkkr area-of-effect Specials) and foe's follow-up attack" =>
        { 'strikes' => 'follow_up', 'aoe' => true },
      'area-of-effect Specials' => { 'strikes' => 'none', 'aoe' => true },
      "foe's Specials" => { 'strikes' => 'all', 'special' => true },
      "foe's attack" => { 'strikes' => 'all' },
      "magic foe's first attack" => {},
    }.each do |text, strikes|
      it("reads #{text}") { expect(described_class::Sources.parse(text)).to eq(strikes) }
    end
  end

  it 'reads Potent Follow and its two cases' do
    node = sentence('If decreasing the Spd difference necessary to make a follow-up attack by 25 would allow unit to ' \
                    'trigger a follow-up attack (excluding guaranteed or prevented follow-ups), triggers【Potent ' \
                    'Follow X%】during combat (if unit cannot perform follow-up and attack twice, X = 80; otherwise, ' \
                    'X = 40).')
    expect(node['effects'].first).to include('type' => 'potent_follow', 'percent' => 'X')
    expect(node['variables']['X']['cases'].first['if']['all'].map { |part| part['type'] })
      .to eq(%w[can_follow_up attacks_twice])
  end

  it 'reads a list of conditions with commas' do
    node = sentence("If【Penalty】is active on unit, unit's HP ≤ 99%, or foe's HP ≥ 75%, grants Atk+4 to unit during " \
                    'combat.')
    expect(node['if']['any'].map { |part| part['type'] }).to eq(%w[status_active hp_percent hp_percent])
  end

  it 'reads the changes of the Spd difference for a follow-up' do
    node = sentence('If foe initiates combat, decreases Spd difference necessary for unit to make a follow-up attack ' \
                    'by 10 and increases the Spd difference necessary for foe to make a follow-up attack by X during ' \
                    'combat.')
    expect(node['effects'].map { |effect| effect.slice('who', 'value') })
      .to eq([{ 'who' => 'unit', 'value' => -10 }, { 'who' => 'foe', 'value' => 'X' }])
  end

  describe 'the variables of the notes' do
    it 'reads one case per target' do
      node = sentence('At start of combat, grants Atk/Spd/Def/Res+X to unit during combat ' \
                      '(for unit, X = 10; for allies, X = 5).')
      expect(node['variables']['X']['cases'])
        .to eq([{ 'for' => { 'who' => 'unit' }, 'value' => { 'expr' => '10', 'formula' => 10 } },
                { 'for' => { 'who' => 'allies' }, 'value' => { 'expr' => '5', 'formula' => 5 } },])
    end

    it 'reads a conditional case, the default case, the maximum and the uses' do
      node = sentence("If foe initiates combat, reduces damage from foe's attacks by X during combat (if foe's " \
                      "Def > unit's Def, X = 10 + difference between Def stats × 2; otherwise, X = 10; max 30; " \
                      'once per combat).')
      expect(node).to include('uses' => 1, 'uses_per' => 'combat')
      expect(node['variables']['X']).to include('max' => 30)
      expect(node['variables']['X']['cases'].map { |entry| entry['value']['formula'] })
        .to eq([{ 'sum' => [10, { 'product' => [{ 'difference' => 'def' }, 2] }] }, 10])
    end
  end

  it 'leaves what it does not understand as text' do
    expect(sentence('Unit sings a song.')['effects']).to eq([{ 'type' => 'text', 'text' => 'Unit sings a song' }])
  end

  describe FehSkillEffects::Description::Renderer do
    def render(text)
      described_class.render(FehSkillEffects::Description.parse(text))
    end

    it 'reads a keyword glued to the words around it' do
      expect(render('At start of turn, grants【Gallop】to unit.')).to eq("- start of turn:\n  - {unit} [Gallop]")
    end

    it 'reads a Great Talent' do
      expect(render('At start of turn, grants Spd【Great Talent】+1 to unit.'))
        .to eq("- start of turn:\n  - {unit} Spd [Great Talent]+1")
    end

    it 'reads an additional bonus' do
      expect(render('If unit initiates combat, grants an additional Atk/Spd+3 to unit during combat.'))
        .to eq("- if {unit}{initiates}:\n  - {unit} additional Atk/Spd+3")
    end

    it 'reads the closest foes and the foes around them' do
      expect(render('At start of player phase or enemy phase, inflicts Atk/Spd-5 on closest foes and any foe ' \
                    'within 2 spaces of those foes through their next actions.'))
        .to eq("- start of player/enemy phase:\n  - closest {foes} +{foes} ≤2 Atk/Spd-5 (until next action)")
    end

    it 'reads a target filtered by a stat' do
      expect(render("For foes on the map whose Res < unit's Res at start of combat, inflicts Atk/Res-5 during " \
                    'combat.')).to eq("- for {foes} on map with Res < {unit}:\n  - {foe} Atk/Res-5")
    end

    it 'reads the after-Canto timing' do
      expect(render('After Canto, if unit entered combat on the current turn, grants another action to unit.'))
        .to eq("- after Canto, if {unit} entered combat this turn:\n  - another action")
    end

    it 'reads a Style that attacks an area' do
      expect(render('Unit can attack foes within 6 spaces of unit and 3 rows or 3 columns centered on unit ' \
                    "regardless of unit's range.")).to eq('- attack foes ≤6 and 3×3, any range')
    end

    it "reads the charge per unit's attack" do
      expect(render("If unit's Atk > foe's Atk, grants Special cooldown charge +1 per unit's attack."))
        .to eq("- if {unit} Atk > {foe} Atk:\n  - {unit} Special charge +1/{unit} attack")
    end

    it 'reads the charge per attack' do
      expect(render('If unit initiates combat, grants Special cooldown charge +1 to unit per attack during combat.'))
        .to eq("- if {unit}{initiates}:\n  - {unit} Special charge +1/attack")
    end

    it 'reads a skill given to allies' do
      expect(render('Allies within 2 spaces gain: "If foe uses bow, dagger, magic, or staff, grants Def/Res+2 ' \
                    'during combat."'))
        .to eq("- {allies} ≤2 gain:\n  - if {foe} bow/dagger/magic/staff:\n    - {unit} Def/Res+2")
    end

    it "reads a comparison of unit's or ally's stat" do
      expect(render("If unit's or ally's Def ≥ foe's Def+5, foe suffers a guaranteed follow-up attack."))
        .to eq("- if {unit}/{ally} Def ≥ {foe} Def+5:\n  - {unit} follow up")
    end

    it 'reads a stat threshold at start of battle' do
      expect(render("If unit's Spd ≥ 30 at start of battle, reduces damage from foe's follow-up attack to a " \
                    'maximum of 1.')).to eq("- if {unit} Spd ≥ 30:\n  - damage from {foe} follow-up max 1")
    end

    it 'reads a warp prevention' do
      expect(render('Foes with Range = 1 cannot warp into spaces within 3 spaces of unit.'))
        .to eq('- {foes} range 1 cannot warp ≤3 of {unit}')
    end

    it 'splits the clauses joined by "and when"' do
      expect(render('If unit is within 2 spaces of an ally, inflicts Atk/Res-5 on foe during combat, and when unit ' \
                    'deals damage to foe during combat, restores 4 HP to unit.'))
        .to eq("- if {ally} ≤2 of {unit}:\n  - {foe} Atk/Res-5\n  - if {unit} deals damage:\n    - {unit} heal 4")
    end

    it "ends a damage reduction before unit's next attack" do
      expect(render("If unit initiates combat, reduces damage from foe's first attack by 50% during combat, and " \
                    "unit's next attack deals damage = total damage reduced from foe's first attack."))
        .to start_with("- if {unit}{initiates}:\n  - -50% damage from {foe} first attack\n")
    end

    it 'reads the after-action timing' do
      expect(render('After unit acts (if Canto triggers, after Canto), grants【Canto (1)】to unit.'))
        .to eq("- after action:\n  - {unit} [Canto (1)]")
    end

    it 'shows the cap of a computed amount and its calculation' do
      expect(render("If unit initiates combat, grants bonus to unit's Atk/Spd = number of foes within 2 spaces " \
                    'of unit × 3 (max 9) during combat.'))
        .to eq("- if {unit}{initiates}:\n  - {unit} Atk/Spd+9{*:number of foes within 2 spaces of unit × 3 (max 9)}")
    end

    it 'shows a computed penalty with a minus sign' do
      expect(render("At start of combat, inflicts penalty on foe's Atk = 20% of unit's Def during combat."))
        .to eq("- start of combat:\n  - {foe} Atk-∞{*:20% of unit's Def}")
    end

    it 'shows ∞ for a variable without a cap' do
      expect(render('If unit initiates combat, unit deals +X damage during combat (X = number of allies × 2).'))
        .to eq("- if {unit}{initiates}:\n  - +∞{*:X = number of allies × 2} damage")
    end

    it 'renders a short bullet list with icon placeholders' do
      text = "If unit initiates combat or if foe's HP ≥ 75% at start of combat, grants Atk/Spd/Def/Res+5 to unit " \
             'and inflicts Atk-5 on foe during combat.'
      expect(described_class.render(FehSkillEffects::Description.parse(text)))
        .to eq("- if {unit}{initiates} or {foe} HP ≥ 75%:\n  - {unit} A/S/D/R+5\n  - {foe} Atk-5")
    end
  end

  it 'reads movements next to allies' do
    expect(effects('Unit can move to any space within 2 spaces of an ally within 2 spaces of unit.'))
      .to eq([{ 'type' => 'warp', 'within' => 2, 'ally_within' => 2 }])
    expect(effects('Unit can move to a space adjacent to any ally.')).to eq([{ 'type' => 'warp', 'within' => 1 }])
    expect(effects('Allies within 4 spaces of unit can move to a space adjacent to unit (that turn only).').first)
      .to include('type' => 'guidance', 'within' => 1, 'ally_within' => 4)
  end

  it 'reads what hinders the movement of foes' do
    expect(effects('Spaces diagonally adjacent to unit act as difficult terrain for foes.'))
      .to eq([{ 'type' => 'difficult_terrain', 'who' => 'foes', 'diagonal' => true }])
    expect(effects("If unit's HP ≥ 50%, foes cannot move through spaces adjacent to unit."))
      .to eq([{ 'type' => 'obstruct', 'who' => 'foes', 'within' => 1 }])
    expect(effects('Foes cannot warp into spaces within 4 spaces of unit.'))
      .to eq([{ 'type' => 'prevent_warp', 'within' => 4 }])
    expect(effects('Unit can move 1 extra space.').first['target']).to eq('who' => 'unit')
  end

  it 'reads the allies of some move types' do
    march = 'At start of turn, if unit is adjacent to an armored ally, unit and adjacent armored allies can move 1 ' \
            'extra space.'
    expect(sentence(march)['if']).to include('type' => 'near_ally', 'within' => 1, 'move' => 'armored')
    expect(effects(march).first['target'])
      .to eq('who' => 'allies', 'include' => 'unit', 'within' => 1, 'move' => 'armored')
    orders = 'At start of turn, grants "unit can move 1 extra space" to infantry, armored, and cavalry ' \
             'allies within 2 spaces.'
    expect(effects(orders).first['target'])
      .to eq('who' => 'allies', 'within' => 2, 'move' => %w[infantry armored cavalry])
  end

  it 'reads the warps with some move types' do
    expect(effects('Unit can move to a space adjacent to a flying ally within 2 spaces.'))
      .to eq([{ 'type' => 'warp', 'within' => 1, 'ally_within' => 2, 'move' => 'flying' }])
    expect(effects('Infantry and armored allies within 2 spaces can move to a space adjacent to unit.'))
      .to eq([{ 'type' => 'guidance', 'within' => 1, 'ally_within' => 2, 'move' => %w[infantry armored] }])
  end

  it 'reads the warp to a wounded ally' do
    node = sentence("If an ally's HP ≤ 80%, unit can move to a space adjacent to that ally.")
    expect(node).to include('if' => { 'type' => 'any_ally_hp', 'op' => '≤', 'value' => 80 },
                            'effects' => [{ 'type' => 'warp', 'within' => 1, 'of' => 'that_ally' }],)
  end

  it 'reads the damage reduced which the next attack deals' do
    text = "If unit is within 3 spaces of an ally, reduces damage from foe's first attack by 7 during combat, and " \
           "unit's next attack deals damage = total damage reduced from foe's first attack " \
           '(by any source, including other skills).'
    expect(effects(text).last).to include('type' => 'reflect_damage', 'strikes' => 'first')
  end

  it 'reads boosts of weapons and of the weapon triangle' do
    expect(effects("During combat, boosts unit's Atk by number of allies within 3 spaces × 2 (max: +4).").first)
      .to include('type' => 'grant', 'target' => { 'who' => 'unit' },
                  'items' => [hash_including('stats' => ['atk'], 'type' => 'stat_change',
                                             'value' => hash_including('max' => 4),)],)
    expect(effects('If unit has weapon-triangle disadvantage, reduces Atk by 20%.'))
      .to eq([{ 'type' => 'stat_percent', 'stats' => ['atk'], 'percent' => -20 }])
  end

  it 'gives its own node to each of the four neutralizations of a sentence' do
    text = "Neutralizes effects that guarantee foe's follow-up attacks, prevent unit's follow-up attacks, grant " \
           '"Special cooldown charge +X" to foe, or inflict "Special cooldown charge -X" on unit during combat.'
    expect(effects(text).map { |effect| effect['what'] }).to eq(%w[follow_up_blockers special_charge_effects])
  end

  it 'reads Great Talent with its limits' do
    text = "At start of turn, grants Atk/Spd【Great Talent】+2 to unit.\n" \
           '(This skill grants max of【Great Talent】+20 for unit and【Great Talent】+10 for allies.)'
    talent = described_class.parse(text)['body'].flatten.first['effects'].first
    expect(talent).to include('stats' => %w[atk spd], 'value' => 2, 'max' => 20, 'max_allies' => 10)
  end

  describe 'effects granted without a name' do
    it 'reads a quoted effect as the definition of a status' do
      text = 'At start of player phase or enemy phase, grants "foe cannot make a follow-up attack" to unit and ' \
             'allies within 2 spaces of unit for 1 turn.'
      item = effects(text).first['items'].first
      expect(item).to include('type' => 'effect', 'effect' => 'Foe cannot make a follow-up attack')
      expect(item['body'].first['effects']).to eq([{ 'type' => 'prevent_follow_up', 'who' => 'foe' }])
    end

    it 'reads the status preventing counterattacks' do
      text = 'After combat, inflicts status preventing counterattacks on foe through its next action.'
      item = effects(text).first['items'].first
      expect(item['body'].first['effects']).to eq([{ 'type' => 'prevent_counter', 'who' => 'unit' }])
    end
  end

  it 'names the member of a group in its amounts' do
    text = "For unit and allies within 2 spaces of unit, unit or ally deals damage = 20% of unit's or ally's Spd " \
           'during combat.'
    expect(effects(text).first.dig('value', 'formula', 'term')).to eq('stat' => 'spd', 'of' => 'unit_or_ally')
    expect(effects('For allies within 2 spaces of unit, ally deals +7 damage during combat.').first)
      .to eq('type' => 'damage', 'value' => 7)
  end

  it 'reads what comes after the start-of-turn skills' do
    expect(sentence('After start-of-turn skills trigger, neutralizes two【Penalty】effects on unit.'))
      .to eq('timing' => 'after_start_of_turn',
             'effects' => [{ 'type' => 'neutralize', 'what' => 'penalty_effects', 'who' => 'unit', 'count' => 2 }],)
  end

  it 'reads the first combat of the turn, and a damage cap' do
    text = "If it is unit's first combat initiated by foe this turn, reduces damage from foe's first attack to a " \
           'maximum of 1 during combat.'
    expect(sentence(text)).to include('if' => { 'type' => 'first_combat_of_turn', 'who' => 'unit', 'by' => 'foe' },
                                      'effects' => [{ 'type' => 'damage_cap', 'value' => 1, 'on' => 'first' }],)
  end

  it 'compares counts and sums of stats' do
    expect(sentence('If number of allies within 2 spaces of unit ≥ 2, unit deals +5 damage during combat.')['if'])
      .to include('type' => 'count_compare', 'op' => '≥', 'value' => 2,
                  'formula' => { 'count' => { 'who' => 'allies', 'within' => 2 } },)
    expect(sentence("If unit's Def+Res ≥ foe's Def+Res, unit deals +5 damage during combat.")['if'])
      .to include('type' => 'stat_sum_compare', 'stats' => %w[def res], 'other_stats' => %w[def res])
  end

  describe 'limits in notes' do
    it 'gives a limit to the amount it follows' do
      text = 'Unit deals damage = value of Def【Great Talent】 during combat (max 9; excluding area-of-effect Specials).'
      expect(effects(text).first['value']).to include('max' => 9)
    end

    it 'leaves the limit of X to X' do
      node = sentence('Unit deals damage = X × 5 during combat (X = number of allies within 2 spaces of unit; max 3).')
      expect(node['effects'].first['value']).not_to include('max')
      expect(node.dig('variables', 'X')).to include('max' => 3)
    end

    it 'never gives it to an amount before the last effect' do
      text = "Unit deals damage = unit's HP at start of combat - current HP, × 2 during combat (max 12, min 6) and " \
             "reduces the percentage of foe's non-Special \"reduce damage by X%\" skills by percentage = unit's HP " \
             'at start of combat - current HP, × 10 during combat (max 60%, min 30%).'
      expect(effects(text).first['value']).to include('max' => 12, 'min' => 6)
    end

    it 'counts a reduction for area-of-effect Specials too' do
      text = "Reduces damage from foe's attacks by 15 during combat (including area-of-effect Specials)."
      expect(effects(text).first).to include('aoe' => true)
    end
  end

  it 'reads a penalty on `those stats` with the stats of the effect before' do
    text = 'Inflicts Atk/Def-5 on foe during combat and inflicts penalty on each of those stats = 5 - current ' \
           'penalty on each of those stats during combat (min 0; calculates each stat penalty independently).'
    expect(effects(text).last['items'].first).to include('stats' => %w[atk def], 'value' => hash_including('min' => 0))
  end

  it 'reads the statuses Feud, Fire Emblem and Null Panic' do
    expect(effects("Disables all ally skills (excluding unit's) during combat through unit's next action.").first)
      .to include('type' => 'disable_ally_skills')
    expect(effects('Neutralizes "effective against" bonuses for all movement types.').first['against'])
      .to include('armored', 'flying')
    expect(effects('Neutralizes the "converts bonuses on target into penalties" effect.').first)
      .to eq('type' => 'neutralize', 'what' => 'panic')
  end

  describe 'Divine Veins' do
    let(:aether_raids) { 'or, if defending in Aether Raids, at the start of enemy phase' }

    it 'reads the vein, its spaces and how long it lasts' do
      text = "After unit acts (if Canto triggers, after Canto) #{aether_raids}, applies【Divine Vein (Stone)】to " \
             "unit's space and spaces within 2 spaces of unit for 1 turn."
      expect(sentence(text))
        .to eq('timing' => 'after_action_or_raid_defense',
               'effects' => [{ 'type' => 'apply_vein', 'vein' => 'Stone', 'area' => { 'of' => 'unit', 'within' => 2 },
                               'turns' => 1, }],)
    end

    it 'keeps it apart from the effects during combat' do
      text = 'If unit initiates combat, grants Atk+7 to unit during combat and applies【Divine Vein (Flame)】on 5 ' \
             "spaces in a line centered on foe's space and on the 5 spaces behind those spaces (based on direction " \
             'unit is facing) for 1 turn after combat.'
      node = sentence(text)
      expect(node['effects'].first).to include('type' => 'grant', 'scope' => 'combat')
      expect(node['effects'].last).to include('area' => { 'of' => 'foe', 'line' => 5, 'rows' => 2 })
      expect(node['scope']).to eq('after_combat')
    end

    it 'reads two veins, and the spaces they leave out' do
      text = 'At start of enemy phase (except for in Pawns of Loki), if there is no【Divine Vein (Icicle)】currently ' \
             'applied by unit or allies, applies【Divine Vein (Icicle)】to spaces 2 spaces away from unit for 1 turn ' \
             '(excluding spaces occupied by a foe, destructible terrain other than Divine Vein, or warp spaces in ' \
             "Rival Domains), and【Divine Vein (Vert)】to unit's space and spaces within 3 spaces of unit for 1 turn " \
             '(excluding spaces with【Divine Vein (Icicle)】applied).'
      node = sentence(text)
      expect(node['if']).to eq('type' => 'no_vein', 'veins' => ['Icicle'])
      expect(node['effects']).to match([include('area' => { 'of' => 'unit', 'at' => 2 },
                                                'exclude' => %w[foes destructible warp_spaces],),
                                        include('vein' => 'Vert', 'exclude_vein' => 'Icicle'),])
    end

    it 'reads a condition on the spaces around' do
      text = 'If any space within 2 spaces of unit or foe has a Divine Vein effect applied, is defensive terrain, or ' \
             'counts as difficult or impassable terrain for units other than flying, unit deals +7 damage during ' \
             'combat.'
      expect(sentence(text)['if'])
        .to include('type' => 'near_terrain', 'who' => 'unit_or_foe', 'within' => 2,
                    'terrain' => %w[vein difficult defensive impassable],)
    end

    it 'reads a definition, and which team it concerns' do
      text = "Applies【Divine Vein (Hell)】to foe's space and each space diagonally adjacent to foe's space for 1 turn." \
             "\n\n【Divine Vein (Hell)】\nApplies the following effects on space:\nActs as difficult terrain for foes. " \
             'Inflicts Spd-5 on foes and foes suffer +10 damage during combat.'
      space, terrain, combat = described_class.parse(text)['glossary']['Divine Vein (Hell)']
      expect(space).to eq('space' => 'foes')
      expect(terrain['effects'].first).to include('type' => 'difficult_terrain', 'within' => 0)
      expect(combat['effects'].map { |effect| effect['type'] }).to eq(%w[inflict damage_taken])
    end
  end

  it 'needs every condition of `if ..., if ...`' do
    text = "If unit's HP ≥ 25%, if foe's HP ≥ 50%, grants Atk+5 to unit during combat."
    expect(sentence(text)['if']).to include('all' => [include('value' => 25), include('value' => 50)])
  end

  describe 'Savior' do
    it 'reads who triggers it' do
      text = 'If a foe uses bow, dagger, magic, or staff and initiates combat against an ally within 2 spaces of ' \
             'unit, triggers【Savior】on unit.'
      node = sentence(text)
      expect(node['if']).to eq('type' => 'foe_attacks_ally', 'weapons' => %w[bow dagger magic staff], 'within' => 2)
      expect(node['effects']).to eq([{ 'type' => 'keyword', 'keyword' => 'Savior', 'target' => { 'who' => 'unit' } }])
    end

    it 'reads the other wordings' do
      conditions = ["foe's Range = unit's Range and foe initiates combat against an ally within 2 spaces of unit",
                    'a magic, staff, or dragon foe initiates combat against an ally within 2 spaces of unit',
                    'a foe initiates combat against an ally within 2 spaces of unit',]
      nodes = conditions.map { |text| sentence("If #{text}, triggers Savior on unit.")['if'].except('type', 'within') }
      expect(nodes).to eq([{ 'range' => 'unit' }, { 'weapons' => %w[magic staff dragon] }, {}])
    end

    it 'reads what stops it' do
      expect(sentence("When unit is in combat, foes' Savior effects will not trigger."))
        .to eq('effects' => [{ 'type' => 'disable_foe_savior' }])
      expect(sentence("Unit's Savior effects will not trigger."))
        .to eq('effects' => [{ 'type' => 'disable_savior', 'who' => 'unit' }])
    end

    it 'reads the effects it stops' do
      text = "If foe initiates combat, unit can counterattack before foe's first attack. (Excluding when unit's " \
             'Savior effect triggers.)'
      expect(described_class.parse(text)['body'].first.first)
        .to include('except' => { 'type' => 'savior', 'who' => 'unit' }, 'effects' => [{ 'type' => 'vantage' }])
    end

    it 'reads the amount it replaces' do
      text = "Grants bonus to unit's Atk/Spd = number of allies within 3 spaces of unit × 3, + 5 (max 14; if unit " \
             'triggers Savior, value is treated as 14) during combat.'
      expect(sentence(text)['effects'].first['items'].first['value'])
        .to include('max' => 14, 'treated_as' => { 'if' => { 'type' => 'savior', 'who' => 'unit' }, 'value' => 14 })
    end

    it 'reads the variable it replaces' do
      text = 'Unit deals +Y damage during combat (Y = number of allies within 3 spaces of unit; max 3; if unit ' \
             'triggers Savior, Y is treated as 3).'
      expect(sentence(text)['variables']['Y']['cases'].first)
        .to include('if' => { 'type' => 'savior', 'who' => 'unit' }, 'value' => include('formula' => 3))
    end
  end

  describe 'Dragonflowers' do
    let(:cases) do
      [['≥', 5, 7], ['=', 4, 6], ['≤', 2, 4]].map do |op, times, bonus|
        { 'if' => { 'type' => 'dragonflowers', 'who' => 'unit', 'op' => op, 'value' => times },
          'value' => { 'expr' => bonus.to_s, 'formula' => bonus }, }
      end
    end

    it 'reads the condition' do
      text = 'If unit has been enhanced using Dragonflowers ten or more times, grants Atk+6 to unit during combat.'
      expect(sentence(text)['if']).to eq('type' => 'dragonflowers', 'who' => 'unit', 'op' => '≥', 'value' => 10)
    end

    it 'reads the amount' do
      text = 'Unit deals damage = number of times unit has been enhanced using Dragonflowers × 2, + 5 (max 25) ' \
             'during combat.'
      expect(effects(text).first['value'])
        .to include('max' => 25, 'formula' => { 'sum' => [{ 'product' => [{ 'dragonflowers' => 'unit' }, 2] }, 5] })
    end

    it 'reads a bonus by steps, in a note or in the next sentence' do
      grants = "Grants bonus to unit's Atk/Spd during combat based on the number of times unit has been enhanced " \
               'using Dragonflowers'
      steps = 'ive or more times grants +7, four times grants +6, and two or fewer times grants +4'
      ["#{grants} (f#{steps}).", "#{grants}. (F#{steps}.)"].each do |text|
        node = sentence(text)
        expect(node['effects'].first['items'].first).to include('value' => 'X', 'type' => 'stat_change')
        expect(node['variables']['X']['cases']).to eq(cases)
      end
    end
  end

  describe 'movement after combat' do
    let(:initiates) { { 'type' => 'initiates', 'who' => 'unit' } }

    it 'reads who moves' do
      { 'unit moves 1 space away' => { 'type' => 'move_away', 'who' => 'unit', 'value' => 1 },
        'foe is moved 1 space away' => { 'type' => 'move_away', 'who' => 'foe', 'value' => 1 },
        'unit and target foe swap spaces' => { 'type' => 'swap_spaces', 'with' => 'foe' }, }.each do |text, effect|
        expect(sentence("If unit initiates combat, #{text} after combat."))
          .to eq('if' => initiates, 'scope' => 'after_combat', 'effects' => [effect])
      end
    end

    it 'reads the two sentences of Drag Back as one' do
      text = "If unit initiates combat, unit moves 1 space away after combat. Target foe moves to unit's " \
             'previous space.'
      body = described_class.parse(text)['body'].flatten
      expect(body.map { |node| node['effects'].map { |effect| effect['type'] } }).to eq([%w[move_away follow]])
    end
  end
end
