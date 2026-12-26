# frozen_string_literal: true

RSpec.describe FehSkillEffects::Description::Text do
  def body(text)
    described_class.segment(text)[:body]
  end

  it 'joins the stats of a wrapped list without a space' do
    expect(body("grants Atk/Spd/Def/\nRes+2 to\nunit.")).to eq(['grants Atk/Spd/Def/Res+2 to unit.'])
  end

  it 'joins a word cut at its hyphen without a space' do
    expect(body("excluding area-of-\neffect Specials.")).to eq(['excluding area-of-effect Specials.'])
  end

  it 'puts the same spaces around every keyword' do
    expect(body("grants【Dodge】and\n【Canto】to unit.")).to eq(['grants 【Dodge】 and 【Canto】 to unit.'])
  end

  it 'reads stats wrapped after a slash' do
    parsed = FehSkillEffects::Description.parse("Grants Atk/Spd/Def/\nRes+2 to unit during combat.")
    expect(parsed['body'].flatten.first['effects'].first['items'].first)
      .to include('stats' => %w[atk spd def res], 'value' => 2)
  end

  it 'gives a status glued to the next words to the whole group' do
    text = 'If a Rally or movement Assist skill is used by unit, grants【Foe Penalty Doubler】and Special cooldown ' \
           'count-1 to unit, target ally, and allies within 3 spaces of target ally after movement (Special cooldown ' \
           'count-1 effect granted only once per turn).'
    targets = FehSkillEffects::Description.parse(text)['body'].flatten.map { |node| node['effects'].first['target'] }
    expect(targets).to all(include('who' => 'allies', 'include' => 'unit_and_target', 'within' => 3))
  end
end
