# frozen_string_literal: true

RSpec.describe FehDataBuilder::Description::Captains do
  def parse(text) = FehDataBuilder::Description.parse(described_class.normalize(text))
  def sentence(text) = parse(text)['body'].flatten.first
  def target(text) = sentence(text)['effects'].first['target']

  let(:around) { { 'who' => 'allies', 'include' => 'unit', 'within' => 2 } }
  let(:burden) do
    'If captain uses or is targeted by a Rally or movement Assist skill, inflicts Gravity (Movement = 1 space) on ' \
      'foes with Range = 2 in cardinal directions of captain and target ally or captain and targeting ally after ' \
      'movement (once per turn; triggers only when there are targets that can be inflicted with Gravity).'
  end
  let(:remedy) do
    "At start of turns 2 through 5, grants Dosage\nand Bulwark to captain for 1 turn.\n\n" \
      "Dosage:\nRestores 10 HP to unit after combat.\n\n" \
      "Bulwark:\nFoes with Range = 1 cannot move through spaces adjacent to unit."
  end

  it 'reads the captain as the unit which has the skill' do
    expect(target("Grants Spd+5 to captain during\ncombat.")).to eq('who' => 'unit')
  end

  it 'reads the turns' do
    turns = sentence('At start of turns 2-5, grants Atk+6 to captain for 1 turn.').dig('if', 'all')
    expect(turns.map { |turn| turn.values_at('type', 'op', 'value') }).to eq([['turn', '≥', 2], ['turn', '≤', 5]])
  end

  it 'reads the units around the captain' do
    text = "At start of turns 2-5, grants Atk+6\nto captain and allies within 2 spaces of captain\nfor 1 turn."
    expect(target(text)).to eq(around)
  end

  it 'reads the effects given to the units around the captain' do
    expect(sentence('Captain and allies within 2 spaces of captain make guaranteed follow-up attacks.')).to eq(
      'gain' => around, 'skill' => [{ 'scope' => 'combat', 'effects' => [{ 'type' => 'follow_up', 'who' => 'unit' }] }],
    )
  end

  it 'reads the whole team, captain included' do
    node = sentence("When a foe's Savior effect triggers, inflicts Def/Res-4 on that foe during combat and that foe " \
                    'cannot counterattack.')
    expect([node['gain'], node['skill'].first['if'], node['skill'].first['effects'].map { |effect| effect['type'] }])
      .to eq([{ 'who' => 'unit_and_allies' }, { 'type' => 'savior', 'who' => 'foe' }, %w[inflict prevent_counter]])
  end

  it 'reads the foes next to each other' do
    text = 'At start of turns 2-5, if any foe is adjacent to another foe, inflicts Atk/Def/Res-7 on that foe through ' \
           'its next action.'
    expect(target(text)).to eq('who' => 'foes', 'within' => 1, 'of' => 'another_foe')
  end

  it 'reads the foes in line with the two units of an Assist skill' do
    expect(target(burden)).to eq('who' => 'foes', 'cardinal' => true, 'of' => 'unit_and_target', 'range' => 2)
  end

  it 'keeps the range of the foes in the simplified text' do
    expect(FehDataBuilder::Description::Renderer.render(parse(burden))).to include('{foes} range 2 in line')
  end

  it 'reads the limit of uses' do
    expect(sentence(burden)).to include('uses' => 1, 'uses_per' => 'turn')
  end

  it 'gives their definitions to the keywords written without brackets' do
    expect(parse(remedy)['glossary'].keys).to eq(%w[Dosage Bulwark])
  end

  it 'keeps what only exists in Summoner Duels as text' do
    effects = sentence('Attack first every turn (unless foe also has Quick Draw).')['effects']
    expect(effects).to eq([{ 'type' => 'text', 'text' => 'Attack first every turn' }])
  end
end
