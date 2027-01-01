# frozen_string_literal: true

require 'spec_helper'

RSpec.describe FehDataBuilder::Skills do
  let(:all_weapons) { (1 << 24) - 1 }

  def skill(id, name: id, **fields)
    messages["MSID_#{id}"] = name
    { 'id_tag' => "SID_#{id}", 'name_id' => "MSID_#{id}", 'desc_id' => "MSID_H_#{id}", 'refine_base' => nil,
      'refine_id' => nil, 'refine_sort_id' => 0, 'prerequisites' => [nil, nil], 'category' => 3, 'icon_id' => 7,
      'exclusive' => false, 'enemy_only' => false, 'arcane_weapon' => false, 'sp_cost' => 100, 'range' => 0,
      'might' => 0, 'cooldown_count' => 0, 'wep_equip' => all_weapons, 'mov_equip' => 0b1111, 'wep_effective' => 0,
      'mov_effective' => 0, 'ability_id' => 0, **fields.transform_keys(&:to_s), }
  end

  def weapon(id, **) = skill(id, category: 0, wep_equip: 1, might: 14, range: 1, sp_cost: 300, **)

  def refine(id, base, sort_id, **)
    weapon(id, name: base, refine_base: "SID_#{base}", refine_sort_id: sort_id, sp_cost: 400, **)
  end

  def hero(id, slots, **fields)
    messages.merge!("MPID_#{id}" => id, "MPID_HONOR_#{id}" => 'Hero')
    { 'id_tag' => "PID_#{id}", 'id_num' => 5, 'face_folder' => 'ch01_00_Ann_F_Normal', 'legendary' => nil,
      'timestamp' => nil, 'version_num' => 1000, 'skills' => slots, **fields.transform_keys(&:to_s), }
  end

  def messages = @messages ||= {}

  def build(skills, heroes: [], seals: [], updates: [])
    assets = instance_double(FehDataBuilder::Assets, messages:, skills:, costumes: [], updates: [heroes],
                                                     captain_skills: [],)
    allow(assets).to receive(:records).with('Person').and_return(heroes)
    allow(assets).to receive(:records).with('SkillAccessory').and_return(seals.map { |id| { 'id_tag' => "SID_#{id}" } })
    described_class.new(assets, FehDataBuilder::Updates.new(updates))
  end

  def rows(...) = build(...).skills.to_h { |row| [row['id'], row] }

  it 'reads an inheritable skill' do
    expect(rows([skill('A')])).to eq(
      'SID_A' => { 'id' => 'SID_A', 'name' => 'A', 'category' => 'passivea', 'icon_id' => 7, 'sp' => 100, 'tier' => 1,
                   'restrictions' => { 'moves' => { 'none' => true }, 'weapons' => { 'none' => true } }, },
    )
  end

  it 'keeps the exclusive skills of the heroes, not those of the enemies' do
    skills = [skill('Hero', exclusive: true), skill('Boss', exclusive: true), skill('Enemy', enemy_only: true),
              skill('Captain', category: 10), skill('Unnamed', name: nil),]
    rows = rows(skills, heroes: [hero('Ann', [['SID_Hero']])])
    expect(rows.keys).to eq(['SID_Hero'])
    expect(rows['SID_Hero']).to include('is_prf' => true)
  end

  it 'gives the area of the area-of-effect Specials' do
    area = { ability_id: 12, skill_params: { 'atk' => 4 } }
    rows = rows([skill('Area', category: 2, **area), skill('Other', category: 2), skill('Passive', **area)])
    expect(rows.transform_values { |row| row['area_shape'] })
      .to eq('SID_Area' => 4, 'SID_Other' => nil, 'SID_Passive' => nil)
  end

  it 'keeps the refines with an effect' do
    skills = [weapon('Sword'), refine('Sword_A', 'Sword', 1), refine('Sword_ATK', 'Sword', 101, sp_cost: 450),
              refine('Sword_神_RES', 'Sword', 1),]
    rows = rows(skills)
    expect(rows.keys).to eq(%w[SID_Sword SID_Sword_A])
    expect(rows['SID_Sword']).to include('has_refine' => true, 'refines_max_sp' => 450, 'weapon_type' => 'Red Sword')
    expect(rows['SID_Sword_A']).to include('base_id' => 'SID_Sword', 'refine_kind' => 'skill1', 'is_prf' => true)
  end

  it 'links the tiers, without those which are not exported' do
    skills = [skill('A1'), skill('A2', prerequisites: ['SID_A1', nil]), skill('A3', prerequisites: ['SID_A2', nil]),
              skill('Boss', exclusive: true, prerequisites: ['SID_A1', nil]),]
    rows = rows(skills, seals: %w[A1 A2])
    expect(rows['SID_A1']).to include('tier' => 1, 'upgrade_ids' => ['SID_A2'])
    expect(rows['SID_A3']).to include('tier' => 3, 'downgrade_ids' => ['SID_A2'])
    expect(rows['SSID_A2']).to include('category' => 'sacredseal', 'tier' => 2, 'downgrade_ids' => ['SSID_A1'])
    expect(rows['SSID_A2']).not_to include('upgrade_ids')
  end

  it 'summarizes the weapons which can or can not use a skill' do
    no_bow = all_weapons & ~0b1111000
    skills = { 'NoBow' => no_bow, 'Melee' => 0b111, 'Red' => 0b100010000100010001001 }.map do |id, mask|
      skill(id, wep_equip: mask, mov_equip: 0b0011)
    end
    expect(rows(skills).values.to_h { |row| [row['id'], row['restrictions']['weapons']] }).to eq(
      'SID_NoBow' => { 'can_not_use' => ['All Bow'] }, 'SID_Melee' => { 'can_use' => ['All Melee'] },
      'SID_Red' => { 'can_use' => ['Red'] },
    )
  end

  describe 'releases' do
    def update(version, date, **lists) = { 'version' => version, 'date' => date, **lists.transform_keys(&:to_s) }
    def releases(rows) = rows.transform_values { |row| row.values_at('version', 'release_date') }

    it 'takes the first owner' do
      heroes = [hero('Ann', [['SID_A']], timestamp: '2026-04-05T07:00:00Z', version_num: 1002),
                hero('Bob', [['SID_A']], timestamp: '2026-02-05T07:00:00Z', version_num: 1001),]
      expect(releases(rows([skill('A')], heroes:))).to eq('SID_A' => %w[10.1 2026-01-05])
    end

    it 'takes the update of a refine, and of a new weapon' do
      updates = [update('10.4', '2026-04-07', refines: [{ 'unit' => 'Ann: Hero', 'weapon' => 'Sword' }]),
                 update('10.5', '2026-05-07', refines: [{ 'unit' => 'Ann: Hero', 'weapon' => 'Axe', 'new' => true }]),]
      skills = [weapon('Sword'), refine('Sword_A', 'Sword', 1), weapon('Axe'), refine('Axe_A', 'Axe', 1)]
      expect(releases(rows(skills, heroes: [hero('Ann', [['SID_Sword']])], updates:))).to eq(
        'SID_Sword' => ['10.0', nil], 'SID_Sword_A' => %w[10.4 2026-04-07],
        'SID_Axe' => %w[10.5 2026-05-07], 'SID_Axe_A' => %w[10.5 2026-05-07],
      )
    end

    it 'takes the update of a remix, for the lower tiers too' do
      updates = [update('10.4', '2026-04-07', remixes: [{ 'unit' => 'Ann: Hero', 'skills' => ['A2'] }])]
      skills = [skill('A1'), skill('A2', prerequisites: ['SID_A1', nil]), skill('B')]
      builder = build(skills, heroes: [hero('Ann', [%w[SID_A1 SID_A2 SID_B]])], updates:)
      expect(builder.owners.to_h { |row| [row['skill_id'], row['addition_date']] })
        .to eq('SID_A1' => '2026-04-07', 'SID_A2' => '2026-04-07', 'SID_B' => nil)
      expect(builder.skills.map { |row| row.values_at('version', 'release_date_verified') })
        .to eq([['10.4', 'manually'], ['10.4', 'manually'], ['10.0', nil]])
    end

    it 'refuses an unknown name' do
      updates = [update('10.4', '2026-04-07', refines: [{ 'unit' => 'Bob: Hero', 'weapon' => 'Sword' }])]
      expect { rows([weapon('Sword')], updates:) }.to raise_error(ArgumentError, /Bob: Hero/)
    end

    it 'refuses an unknown hero or skill in a remix' do
      { 'Bob: Hero' => 'A1', 'Ann: Hero' => 'A3' }.each do |unit, name|
        updates = [update('10.4', '2026-04-07', remixes: [{ 'unit' => unit, 'skills' => [name] }])]
        expect { build([skill('A1')], heroes: [hero('Ann', [%w[SID_A1]])], updates:).skills }
          .to raise_error(ArgumentError, /#{unit == 'Ann: Hero' ? 'A3 \(Ann: Hero\)' : unit}/)
      end
    end

    it 'refuses an unknown inheritable skill' do
      updates = [update('10.4', '2026-04-07', inheritables: [{ 'skill' => 'Swrod', 'new' => true }])]
      expect { rows([weapon('Sword')], updates:) }.to raise_error(ArgumentError, /Swrod/)
    end
  end

  it 'gives the rarities of the owners, and the skill of a duo hero' do
    slots = [['SID_A', *Array.new(7)], ['SID_A', *Array.new(6), 'SID_B']]
    builder = build([skill('A'), skill('B')],
                    heroes: [hero('Ann', slots, legendary: { 'kind' => 2, 'duo_skill_id' => 'SID_A' })],)
    expect(builder.owners).to eq(
      [['DUO_PID_Ann', 0, 1], ['SID_A', 1, 1], ['SID_B', 0, 2]].map do |id, default, unlock|
        { 'unit_id' => 'PID_Ann', 'skill_id' => id, 'default' => default, 'unlock' => unlock }
      end,
    )
    expect(builder.skills.find { |row| row['category'] == 'duo' }).to eq(
      'id' => 'DUO_PID_Ann', 'name' => 'Ann: Hero', 'category' => 'duo', 'is_prf' => true, 'tier' => 1,
      'version' => '10.0',
    )
  end

  it 'separates what a refine adds, and the keywords' do
    messages.merge!('MSID_H_Sword_A' => "$aGrants\nAtk+3.",
                    'MSID_H_E' => "Grants\n【Dodge】to unit.\n\n【Dodge】\nIt dodges.",)
    skills = [weapon('Sword'), refine('Sword_A', 'Sword', 1, refine_id: 'SID_E'), skill('E', enemy_only: true)]
    expect(build(skills).descriptions).to eq(
      [{ 'id' => 'SID_Sword_A',
         'full' => 'Grants Atk+3.<br><br>Grants【Dodge】to unit.<br><br>【Dodge】<br>It dodges.',
         'base' => 'Grants Atk+3.', 'upgrade' => 'Grants【Dodge】to unit.',
         'upgrade_keywords' => ['【Dodge】<br>It dodges.'], }],
    )
  end
end
