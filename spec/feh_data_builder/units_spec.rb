# frozen_string_literal: true

require 'spec_helper'

RSpec.describe FehDataBuilder::Units do
  def person(id, **fields)
    { 'id_tag' => "PID_#{id}", 'id_num' => 5, 'face_folder' => 'ch01_00_Ann_F_Normal', 'legendary' => nil,
      'timestamp' => nil, 'version_num' => 1100, 'series' => 1, 'origins' => 0b10, 'sort_value' => 200,
      'weapon_type' => 0, 'move_type' => 0, 'permanent_hero' => false, 'refresher' => false, 'base_vector_id' => 83,
      'dragonflowers' => { 'max_count' => 5 }, 'skills' => [['SID_1', nil], ['SID_1', nil]],
      'base_stats' => { 'hp' => 17, 'atk' => 7, 'spd' => 10, 'def' => 8, 'res' => 2 },
      'growth_rates' => { 'hp' => 50, 'atk' => 60, 'spd' => 70, 'def' => 40, 'res' => 35 },
      **fields.transform_keys(&:to_s), }
  end

  def build(*persons, names: {}, costumes: [], updates: [])
    messages = persons.to_h { |hero| [hero['id_tag'].delete_prefix('PID_'), 'Ann'] }.merge(names).flat_map do |id, name|
      [["MPID_#{id}", name], ["MPID_HONOR_#{id}", 'Sun’s Dawn']]
    end
    skills = [{ 'id_tag' => 'SID_1', 'category' => 0, 'sp_cost' => 400 }]
    assets = instance_double(FehDataBuilder::Assets, messages: messages.to_h, skills:, costumes:,
                                                     records: persons, updates: [persons],)
    described_class.new(assets, FehDataBuilder::Updates.new(updates))
  end

  def unit(names: {}, costumes: [], updates: [], **)
    build(person('A', **), names:, costumes:, updates:).units.first
  end

  def names(persons) = build(*persons).units.to_h { |unit| [unit['id'], unit['abbreviated_name']] }

  it 'reads a hero' do
    expect(unit).to eq(
      'id' => 'PID_A', 'name' => 'Ann', 'title' => 'Sun’s Dawn', 'full_name' => "Ann: Sun's Dawn",
      'abbreviated_name' => 'Ann', 'gender' => 'F', 'move_type' => 'Infantry', 'weapon_type' => 'Red Sword',
      'games' => [1], 'id_int' => 5, 'origin' => '010000000200', 'book' => 11,
      'max_df' => 5, 'version' => '11.0', 'bst' => 159, 'max_score' => 760, 'skills_max_sp' => 2600,
      'image_url_for_portrait' => 'https://data.feh-peeler.com/assets/high/Common/Face/ch01_00_Ann_F_Normal/Face_FC.png',
    )
  end

  it 'puts the main game first' do
    expect(unit(series: 16, origins: 0b10000000000000001)['games'])
      .to eq([16, 0])
  end

  it 'dates the refines and the remixes from the first update' do
    row = { 'unit' => 'Ann: Sun’s Dawn' }
    updates = [{ 'version' => '10.0', 'date' => '2025-12-08', 'refines' => [row], 'remixes' => [row] },
               { 'version' => '9.8', 'date' => '2025-07-07', 'refines' => [row] },]
    expect(unit(updates:)).to include('refine_date' => '2025-07-07', 'remix_date' => '2025-12-08')
  end

  it 'reads the legendary heroes' do
    expect(unit(legendary: { 'kind' => 1, 'element' => 1, 'bst' => 185 }))
      .to include('is_legendary' => true, 'element' => 'Fire', 'duel_score' => 185)
  end

  it 'gives the icon of the mythic heroes' do
    icons = [[false, false], [true, false], [true, true]].map do |extra, reinforcement|
      effects = { 'ae_extra' => extra, 'ae_reinforcement' => reinforcement }
      unit(legendary: { 'kind' => 1, 'element' => 5, 'bst' => 0, **effects }).slice('is_mythic', 'mythic_icon')
    end
    expect(icons).to eq([1, 2, 3].map { |icon| { 'is_mythic' => true, 'mythic_icon' => icon } })
  end

  it 'gives the skill of the duo, harmonized and emblem heroes' do
    fields = %w[duo_skill_id emblem_skill_id]
    skills = [2, 3, 7].map do |kind|
      unit(legendary: { 'kind' => kind, 'bst' => 0, 'duo_skill_id' => 'SID_B' }).values_at(*fields)
    end
    expect(skills).to eq([['SID_B', nil], ['SID_B', nil], [nil, 'SID_B']])
  end

  it 'gives the stats a hero grants to its allies' do
    none = { 'hp' => 0, 'atk' => 0, 'spd' => 0, 'def' => 0, 'res' => 0 }
    boosts = [{ 'hp' => 3, 'atk' => 2 }, {}].map do |given|
      unit(legendary: { 'kind' => 1, 'element' => 1, 'bst' => 0, 'bonus_effect' => none.merge(given) })['ally_boost']
    end
    expect(boosts).to eq([{ 'hp' => 3, 'atk' => 2 }, nil])
  end

  it 'sorts the heroes by name, without the accents' do
    heroes = %w[A B C].map { |id| person(id) }
    expect(build(*heroes, names: { 'A' => 'Lyn', 'B' => 'Líf', 'C' => 'Þor' }).units.map { |unit| unit['name'] })
      .to eq(%w[Líf Lyn Þor])
  end

  it 'gives the arts, and the resplendent ones' do
    expect(build(person('A'), costumes: [{ 'hero_id' => 'PID_A' }]).arts.first).to include(
      'art_c' => 'https://data.feh-peeler.com/assets/high/Common/Face/ch01_00_Ann_F_Normal/BtlFace_C.png',
      'art_resp_a' => 'https://data.feh-peeler.com/assets/high/Common/Face/ch01_00_Ann_F_NormalEX01/Face.png',
    )
  end

  it 'gives no resplendent art to the others' do
    expect(build(person('A')).arts.first.keys).to eq(%w[id art_a art_b art_c art_d])
  end

  it 'computes the stats' do
    expect(build(person('A')).stats.first).to include(
      'level1_hp' => 18, 'growth_rate_hp' => 50, 'bv_id' => 83, 'level40_hp' => 40, 'level40_spd' => 41,
      'iv_hp' => 'bane', 'iv_atk' => nil, 'iv_spd' => 'boon',
    )
  end

  it 'gives the same rank to the same stats' do
    weak = { 'hp' => 16, 'atk' => 7, 'spd' => 10, 'def' => 8, 'res' => 2 }
    ranks = build(person('A', base_stats: weak), person('B'), person('C')).ranks
    expect(ranks.map { |row| row.values_at('rank_hp', 'rank_atk', 'rank_bst') })
      .to eq([[3, 1, 3], [1, 1, 1], [1, 1, 1]])
  end

  describe 'guesses' do
    let(:seasonal) { person('A', face_folder: 'ch51_13_Ann_F_NewYear26', timestamp: '2027-02-01T07:00:00Z') }

    it 'deduces the release date and the theme' do
      expect(build(seasonal).units.first).to include(
        'release_date' => '2027-01-01', 'theme' => 'new_year', 'is_special' => true, 'abbreviated_name' => 'NY!Ann',
      )
    end

    it 'reads those of a duo from the other heroes of its update' do
      duo = person('B', face_folder: 'ch51_14_Bea_FM_Pair', legendary: { 'kind' => 2, 'bst' => 225 })
      expect(build(seasonal, duo).units.last).to include(
        'gender' => 'FM', 'release_date' => '2027-01-01', 'is_special' => true, 'is_duo' => true, 'duel_score' => 225,
      )
    end

    it 'gives no date when the update has none' do
      expect(unit).not_to include('release_date')
    end

    it 'finds the brave and the fallen heroes' do
      heroes = [person('A', face_folder: 'ch17_02_Ann_F_ELECTION026', legendary: { 'kind' => 5 }),
                person('B', face_folder: 'ch17_03_Ann_F_Dark04'),]
      expect(names(heroes)).to eq('PID_A' => 'B!R!Ann', 'PID_B' => 'F!Ann')
    end
  end

  describe FehDataBuilder::Units::Theme do
    it 'depends on the year' do
      dates = %w[2026-12-24 2026-12-25 2027-01-05 2026-01-06 2024-08-01 2023-08-01 2018-09-01 2019-09-01 2026-07-01]
      expect(dates.map { |date| described_class.for(date) })
        .to eq(['winter', 'new_year', 'new_year', 'ilia', 'hs', 'tea', nil, 'dance', 'cheerleaders'])
    end
  end
end
