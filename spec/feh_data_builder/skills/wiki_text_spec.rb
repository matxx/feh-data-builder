# frozen_string_literal: true

RSpec.describe FehDataBuilder::Skills::WikiText do
  it 'finds the keywords without definition' do
    row = { 'full' => 'Grants【Dodge】and【Canto (２)】.<br><br>【Dodge】<br>As【Null Panic】.<br><br>【Canto (2)】<br>Moves.',
            'base_keywords' => ['【Dodge】<br>As【Null Panic】.'], 'upgrade_keywords' => ['【Canto (2)】<br>Moves.'], }

    expect(described_class.undefined_keywords(row)).to eq(['【Canto (２)】', '【Null Panic】'])
  end
end
