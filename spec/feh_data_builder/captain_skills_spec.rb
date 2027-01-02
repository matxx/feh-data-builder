# frozen_string_literal: true

RSpec.describe FehDataBuilder::CaptainSkills do
  subject(:builder) { described_class.new(assets, FehDataBuilder::Updates.new(updates)) }

  let(:updates) { [{ 'version' => '8.0', 'date' => '2023-12-06' }] }
  let(:assets) { instance_double(FehDataBuilder::Assets, captain_skills:, messages:) }
  let(:captain_skills) do
    [['211201_embla', record('無し', 0)], ['211201_embla', record('叱咤激励', 11)], ['v0800a_kakusei', record('堅塞固塁', 20)]]
  end
  let(:messages) do
    { 'MID_REALTIME_PVP_SKILL_叱咤激励' => 'Rallying Cry', 'MID_REALTIME_PVP_SKILL_堅塞固塁' => 'Impregnable',
      'MID_REALTIME_PVP_SKILL_H_叱咤激励' => "Grants Atk+6\nto captain during combat.",
      'MID_REALTIME_PVP_SKILL_H_堅塞固塁' => 'Grants Spd+5 to captain during combat.', }
  end

  def record(tag, icon)
    { 'id_tag' => tag, 'icon_id' => icon, 'effects' => [{ 'skill_params' => { 'atk' => 6, 'spd' => 0 } }] }
  end

  it 'gives the version and the date of the update, when the name of its file tells it' do
    expect(builder.skills).to eq(
      [{ 'id' => 'CAPTAIN_叱咤激励', 'name' => 'Rallying Cry', 'category' => 'captain', 'icon_id' => 11, 'tier' => 1 },
       { 'id' => 'CAPTAIN_堅塞固塁', 'name' => 'Impregnable', 'category' => 'captain', 'icon_id' => 20, 'tier' => 1,
         'release_date' => '2023-12-06', 'version' => '8.0', },],
    )
  end

  it 'prefers the version which lists the skill to the one of its file' do
    updates << { 'version' => '8.4', 'date' => '2024-04-04', 'captain_skills' => ['Impregnable'] }
    expect(builder.skills.last).to include('release_date' => '2024-04-04', 'version' => '8.4')
  end

  it 'refuses an unknown name' do
    updates << { 'version' => '8.4', 'date' => '2024-04-04', 'captain_skills' => ['Impregnabel'] }
    expect { builder.skills }.to raise_error(ArgumentError, /Impregnabel/)
  end

  it 'keeps the text of the game in the descriptions' do
    expect(builder.descriptions.first)
      .to include('id' => 'CAPTAIN_叱咤激励', 'full' => 'Grants Atk+6 to captain during combat.')
  end

  it 'checks the numbers with the record' do
    expect(builder.effects.map { |entry| entry['check'].slice('checked', 'found').values }).to eq([[1, 1], [1, 0]])
  end
end
