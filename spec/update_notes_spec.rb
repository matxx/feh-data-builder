# frozen_string_literal: true

require 'spec_helper'
require_relative '../.claude/skills/update-refines-and-remixes/extract'

RSpec.describe UpdateNotes do
  it 'splits the heroes, not the titles' do
    expect(described_class.heroes('Ninian: Honest and Tough and Ike: Of Radiance, and Mist: Helpful Sister'))
      .to eq(['Ninian: Honest and Tough', 'Ike: Of Radiance', 'Mist: Helpful Sister'])
  end

  it 'keeps the unknown heroes of a list, which ends at the next weapon' do
    lines = ['Falchion', 'Heroes who can learn this skill:', 'Marth: Altean Prince', 'Chorm: Exalted Prince.',
             'Lucina: Future Witness', 'Sol Katti', 'Hero who can learn this skill: Lyn: Lady of the Plains',]
    expect(described_class.units_after(lines, 0))
      .to eq(['Marth: Altean Prince', 'Chorm: Exalted Prince.', 'Lucina: Future Witness'])
  end

  it 'ends a list at a note' do
    lines = ['Forblaze', 'Hero who can learn this skill:', 'Lilina: Delightful Noble', 'Note: Skills can be learned.']
    expect(described_class.units_after(lines, 0)).to eq(['Lilina: Delightful Noble'])
  end

  it 'reads the new captain skills, not their effects nor the updated ones' do
    lines = ['○ New Captain Skills have been added.', '', '・ ⟦ICON:Flash of Steel⟧Flash of Steel', '',
             '・⟦SKILL⟧Rallying Cry', '', 'At start of turns 2-5, grants Atk+6.', '・ Not a skill',
             '○ Captain Skills are being updated.', '・ ⟦ICON:Erosion⟧Erosion',]
    expect(described_class.captain_skills(lines)).to eq(['Flash of Steel', 'Rallying Cry'])
  end

  it 'reads each version once' do
    expect(described_class.versions(['6.', '6.2', '7.0', '7.0']).tally.values.uniq).to eq([1])
  end

  it 'stops without feh-assets-json' do
    stub_const('ENV', ENV.to_h.merge('FEH_ASSETS_JSON' => '/nowhere'))
    expect { described_class.assets('USEN/Message/Data') }.to raise_error(SystemExit).and output(/nowhere/).to_stderr
  end
end
