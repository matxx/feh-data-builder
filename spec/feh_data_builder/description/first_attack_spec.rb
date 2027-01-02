# frozen_string_literal: true

RSpec.describe FehDataBuilder::Description::FirstAttack do
  let(:reduction) { "Reduces damage from foe's first attack by 7 during combat" }
  let(:both) do
    '("first attack" normally means only the first strike; for effects that grant "unit attacks twice," it means ' \
      'the first and second strikes)'
  end

  def reductions(text)
    nodes = FehDataBuilder::Description.parse(text)['body'].flatten.flat_map { |node| node['effects'] }
    nodes.select { |effect| effect['type'] == 'damage_reduction' }
  end

  it 'is only the first strike when the text does not say more' do
    expect(reductions("#{reduction}.").first).not_to have_key('both_strikes')
  end

  it 'is both strikes for all the reductions of a text which says it once' do
    text = "#{reduction} #{both}.\n\nIf unit initiates combat, reduces damage from foe's first attack by 40% " \
           'during combat.'
    both_strikes = { 'strikes' => 'first', 'both_strikes' => true }
    expect(reductions(text)).to match([include('value' => 7, **both_strikes), include('percent' => 40, **both_strikes)])
  end

  it 'does not change the reductions of the other attacks' do
    text = "#{reduction} #{both}.\n\nReduces damage from foe's attacks by 40% during combat."
    expect(reductions(text).last).not_to have_key('both_strikes')
  end
end
