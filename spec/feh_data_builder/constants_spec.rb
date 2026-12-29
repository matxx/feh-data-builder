# frozen_string_literal: true

require 'spec_helper'

RSpec.describe FehDataBuilder::Constants do
  it 'gives the limits and the choices' do
    stats = %w[hp atk spd def res].to_h { |name| ["level40_#{name}", 40] }
    data = described_class.new(
      units: [{ 'id' => 'B', 'gender' => 'M', 'games' => %w[Y X], 'bst' => 200 }, { 'id' => 'A', 'bst' => 200 }],
      stats: [{ 'id' => 'B', **stats }, { 'id' => 'A', **stats, 'level40_hp' => 41 }],
      skills: [{ 'sp' => 300, 'tier' => 2 }, { 'tier' => 4, 'cd' => 5, 'might' => 16, 'range' => 2 }],
      descriptions: [{ 'base_keywords' => ['b'] }, { 'upgrade_keywords' => %w[a b] }],
    ).data
    expect(data).to include(
      'skills_max_sp' => 300, 'skills_max_tier' => 4, 'units_genders' => ['M'], 'games' => %w[X Y],
      'keywords' => %w[a b], 'units_count' => 2, 'units_max_hp' => 41, 'units_max_hp_ids' => ['A'],
      'units_max_bst' => 200, 'units_max_bst_ids' => %w[A B],
    )
  end
end
