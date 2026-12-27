# frozen_string_literal: true

RSpec.describe FehSkillEffects::Description::Statuses do
  let(:sentences) do
    text = "Grants【Resonance: Shields】to unit.\n\n【Resonance: Shields】\n" \
           'Grants Def/Res+4 during combat and the following effect for 1 turn: ' \
           "\"During unit's first combat in player phase or enemy phase, foe cannot make a follow-up attack.\""
    FehSkillEffects::Description.parse(text)['glossary']['Resonance: Shields']
  end

  # the definitions of the game, on longer lines
  let(:definitions) do
    <<~TEXT.split(/^## (.+)\n/).drop(1).each_slice(2).to_h
      ## Time's Grip
      Inflicts Atk/Spd/Def/Res-4 during combat.
      Neutralizes unit's skills during allies' combat
      through unit's next action.
      ## Goddess of Fate
      Grants Atk/Spd/Def/Res+5 to unit and reduces damage from foe's first attack to a maximum of 1 during
      combat ("first attack" normally means only the first strike; for effects that grant "unit attacks
      twice," it means the first and second strikes; damage reduction effect only applies once per turn on
      player phase and enemy phase for the entire map; effect only triggers when attacked during combat).
      ## Schism
      Neutralizes Triangle Attack, Dual Strike, and Pathfinder effects active on unit through unit's next
      action. Unit is excluded from ally Triangle Attack and Dual Strike effects calculated using numbers
      of allies. When this status (Schism) is neutralized, Triangle Attack, Dual Strike, and Pathfinder
      effects are also neutralized.
      ## Foresight Snare
      If foe initiates combat and there were no combat instances on the current turn yet (player phase and
      enemy phase are counted separately), triggers the following effects:
      - Cancels foe's attack, completing their action.
      - Cancels Foresight Snare granted to your army.
      ## Perform
      After unit acts (if Canto triggers, after Canto; including cases where action is ended due to Canto
      Control), grants another action to unit, and if Canto has already been triggered, re-enables Canto
      (does not trigger when another effect that grants another action to unit has been triggered).

      After the above effect has been triggered, cancels Perform granted to your army (including Pair Up
      cohorts).
      ## Salvage
      When【Canto Control】is applied to unit, if unit's Range = 1, unit can move 2 spaces with Canto
      instead of 1 space, and if unit's Range = 2, unit can move 1 space with Canto instead of 0 spaces.
    TEXT
  end

  it 'reads the effect which a status quotes' do
    expect(sentences.map { |clause| clause['effects'].first['type'] }).to eq(%w[grant prevent_follow_up])
  end

  it 'reads when this effect works' do
    expect(sentences.last['if']).to eq('type' => 'first_combat_of_turn')
  end

  def clauses(name)
    FehSkillEffects::Description.parse("Grants【#{name}】to unit.\n\n【#{name}】\n#{definitions[name]}")['glossary'][name]
  end

  def effects(name) = clauses(name).flat_map { |clause| clause['effects'].to_a }

  it "puts the penalties of Time's Grip on the unit which has it" do
    expect(effects("Time's Grip")).to match([hash_including('type' => 'inflict', 'target' => { 'who' => 'unit' }),
                                             { 'type' => 'disable_own_skills_in_ally_combat' },])
  end

  it 'limits the reduction of Goddess of Fate, not its bonus' do
    expect(clauses('Goddess of Fate').map { |clause| clause['uses_per'] }).to eq([nil, 'map_phase'])
  end

  it 'reads the three effects of Schism' do
    expect(effects('Schism').map { |effect| effect['type'] }).to eq(%w[disable_statuses not_counted removed_together])
  end

  it 'reads the trap of Foresight Snare' do
    expect(effects('Foresight Snare').map { |effect| effect['type'] }).to eq(%w[cancel_attack inflict remove_status])
  end

  it 'reads when Perform works' do
    expect(clauses('Perform').first)
      .to include('timing' => 'after_action', 'if' => { 'type' => 'acted', 'who' => 'unit' })
  end

  it 'reads how Salvage changes Canto Control' do
    expect(effects('Salvage')).to eq([{ 'type' => 'eased_canto_control', 'range_1' => 2, 'range_2' => 1 }])
  end
end
