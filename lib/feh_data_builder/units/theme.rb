# frozen_string_literal: true

module FehDataBuilder
  class Units
    # The theme of the seasonal heroes, from their release date.
    module Theme
      # month => { years => theme }, the last matching one
      BY_MONTH = {
        1 => { 2019.. => 'hostile_spring', 2020.. => nil, 2021..2025 => 'desert', 2026..2026 => 'ilia' },
        2 => { 2017.. => 'dod' },
        3 => { 2017.. => 'spring' },
        4 => { 2019.. => 'picnic', 2020.. => 'kids' },
        5 => { 2017.. => 'wedding' },
        6 => { 2017.. => 'summer' },
        7 => { 2017..2025 => 'summer', 2026..2026 => 'cheerleaders' },
        8 => { 2018..2018 => 'hs', 2020..2021 => 'pirates', 2022..2022 => 'thieves', 2023..2025 => 'tea',
               2024..2024 => 'hs', 2026..2026 => 'hostile_spring', },
        9 => { 2017..2020 => 'dance', 2018..2018 => nil, 2021..2021 => 's12', 2022..2026 => 'nations' },
        10 => { 2017.. => 'halloween' },
        11 => { 2020.. => 'ninjas' },
        12 => { 2017.. => 'winter' },
      }.freeze

      module_function

      def for(date)
        year, month, day = date.split('-').map(&:to_i)
        return 'new_year' if (month == 12 && day >= 25) || (month == 1 && day <= 5)

        BY_MONTH.fetch(month).select { |years, _| years.cover?(year) }.values.last
      end
    end
  end
end
