# frozen_string_literal: true

require 'spec_helper'

RSpec.describe FehDataBuilder::Maps do
  def assets(maps: {}, records: {}, messages: {}, skills: [])
    instance_double(FehDataBuilder::Assets, maps:, skills:, messages:, menu_messages: {}).tap do |double|
      allow(double).to receive(:records) { |kind| records.fetch(kind, []) }
    end
  end

  def map(*units)
    { 'field' => { 'width' => 1, 'height' => 2, 'terrain' => [[0], [3]] }, 'player_pos' => [{ 'x' => 0, 'y' => 1 }],
      'turns_to_win' => 3, 'turns_to_defend' => 0, 'units' => units, }
  end

  def unit(**fields)
    { 'id_tag' => 'EID_1', 'pos' => { 'x' => 0, 'y' => 0 }, 'skills' => ['SID_1', *[nil] * 6, 'SID_2'],
      'stats' => { 'hp' => 40, 'atk' => 30, 'spd' => 20, 'def' => 10, 'res' => 5 }, 'rarity' => 5, 'lv' => 40,
      'cooldown_count' => -1, 'is_enemy' => true, 'spawn_check' => nil, 'spawn_count' => -1, 'spawn_turns' => -1,
      'spawn_target_remain' => -1, 'spawn_target_kills' => -1, **fields.transform_keys(&:to_s), }
  end

  def simplified(**fields)
    described_class.new(assets(maps: { 'PB001' => map(unit(**fields)) })).data.dig('maps', 'PB001', 'units', 0)
  end

  it 'keeps what a battle needs' do
    expect(described_class.new(assets(maps: { 'PB001' => map(unit) })).data['maps']).to eq(
      'PB001' => {
        'width' => 1, 'height' => 2, 'terrain' => [[0], [3]], 'starts' => [[0, 1]], 'turns' => 3,
        'units' => [{ 'id' => 'EID_1', 'at' => [0, 0], 'stats' => [40, 30, 20, 10, 5],
                      'skills' => ['SID_1', *[nil] * 6, 'SSID_2'], 'rarity' => 5, 'level' => 40, }],
      },
    )
  end

  it 'reads the seal of the older maps, without a slot for the attuned skills' do
    expect(simplified(skills: [*[nil] * 6, 'SID_2'])['skills']).to eq([*[nil] * 7, 'SSID_2'])
  end

  it 'tells the allies and the cooldowns' do
    expect(simplified(is_enemy: false, cooldown_count: 0)).to include('ally' => true, 'cooldown' => 0)
  end

  # Skill Studies 338, played in the game: 1 comes at the start of turn 2
  it 'tells the turn of a reinforcement' do
    expect(simplified(spawn_count: 1, spawn_turns: 1)).to include('turn' => 2)
  end

  it 'does not give a turn to the reinforcements which need something else' do
    [{ spawn_check: 'EID_2', spawn_target_kills: 1 }, { spawn_count: 3 }, { spawn_turns: -1 }].each do |fields|
      expect(simplified(spawn_count: 1, spawn_turns: 2, **fields).slice('turn', 'conditional'))
        .to eq('conditional' => true)
    end
  end

  it 'leaves out the placeholders of the modes with a made team, and the maps which are not in the menus' do
    maps = described_class.new(assets(maps: { 'H0001' => map(unit), 'K0001' => map(unit), 'Q0001A' => map(unit),
                                              'K1001' => map, })).data['maps']
    expect(maps.transform_values { |map| map['units'] }).to eq('K0001' => [], 'Q0001A' => [])
  end

  describe FehDataBuilder::Stages do
    def rows(messages, chapters: [], ids: [])
      described_class.new(assets(messages:, records: { 'StageScenario' => chapters }), ids).rows
    end

    it 'puts the difficulties of a map of the story in its chapter' do
      scenarios = { 'A' => 0, 'B' => 1 }.map { |letter, n| { 'id_tag' => "SA021#{letter}", 'difficulty' => n } }
      chapters = [{ 'id_tag' => 'C1002', 'book' => 10, 'is_paralogue' => 0, 'sort_id' => 1,
                    'maps' => scenarios.map { |scenario| { 'scenarios' => [scenario] } }, }]
      messages = { 'MID_CHAPTER_TITLE_C1002' => 'Book X, Chapter 2', 'MID_CHAPTER_C1002' => 'Fire',
                   'MID_STAGE_TITLE_SA021' => 'Chapter 2: Part 1', 'MID_STAGE_SA021' => 'Smoke',
                   'MID_STAGE_TITLE_DIFFICULTY0' => 'Normal', 'MID_STAGE_TITLE_DIFFICULTY1' => 'Hard', }
      expect(rows(messages, chapters:, ids: %w[SA021A SA021B])).to eq(
        [{ 'group' => 'story', 'book' => 10, 'chapter' => 'Chapter 2: Fire', 'name' => 'Part 1: Smoke',
           'maps' => [{ 'id' => 'SA021A', 'difficulty' => 'Normal' }, { 'id' => 'SA021B', 'difficulty' => 'Hard' }], }],
      )
    end

    it 'names the terrains of Aether Raids' do
      messages = { 'MID_SCF_K0001' => 'Springwater', 'MID_SCF_K0001_Ex' => 'Feature: ponds' }
      expect(rows(messages, ids: %w[K0001 K1001])).to eq(
        [{ 'group' => 'aether_raids', 'name' => 'Springwater', 'feature' => 'Feature: ponds',
           'maps' => [{ 'id' => 'K0001' }], }],
      )
    end
  end

  describe FehDataBuilder::Enemies do
    def skill(id, **fields)
      { 'id_tag' => id, 'name_id' => "M#{id}", 'category' => 0, 'might' => 14, 'range' => 1, 'cooldown_count' => -1,
        'refine_base' => nil, 'refine_sort_id' => 0, 'enemy_only' => false, **fields.transform_keys(&:to_s), }
    end

    it 'has the units and the skills no hero has' do
      records = { 'Enemy' => [{ 'id_tag' => 'EID_1', 'move_type' => 1, 'weapon_type' => 15 },
                              { 'id_tag' => 'EID_2', 'move_type' => 0, 'weapon_type' => 0 },],
                  'Person' => [{ 'skills' => [['SID_1', nil]] }], 'SkillAccessory' => [{ 'id_tag' => 'SID_2' }], }
      refined = skill('SID_3', name_id: 'MSID_3', refine_base: 'SID_1', refine_sort_id: 103, might: 15,
                               refine_stats: { 'hp' => 5, 'atk' => 1, 'def' => 4 },)
      maps = { 'PB001' => map(unit, unit(skills: ['SID_3', *[nil] * 7])) }
      double = assets(maps:, records:, skills: [skill('SID_1'), skill('SID_2', category: 7), refined],
                      messages: { 'MEID_1' => 'Cleric', 'MSID_3' => 'Guard Sword+' },)
      expect(described_class.new(double).data).to eq(
        'units' => [{ 'id' => 'EID_1', 'full_name' => 'Cleric', 'move_type' => 'Armored',
                      'weapon_type' => 'Colorless Staff', }],
        'skills' => [{ 'id' => 'SID_3', 'name' => 'Guard Sword+', 'category' => 'weapon', 'might' => 15, 'range' => 1,
                       'stats' => { 'hp' => 5, 'def' => 4 }, }],
      )
    end
  end
end
