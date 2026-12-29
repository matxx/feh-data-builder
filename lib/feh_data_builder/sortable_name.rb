# frozen_string_literal: true

module FehDataBuilder
  # The key which sorts the names: "Líf: Wings of Despair" is with the "L".
  module SortableName
    def self.call(name)
      name.downcase.gsub(/[ðøþæ]/, 'ð' => 'd', 'ø' => 'o', 'þ' => 'th', 'æ' => 'ae')
          .unicode_normalize(:nfd).gsub(/\p{Mn}/, '')
    end
  end
end
