# frozen_string_literal: true

module FehDataBuilder
  class Skills
    # A description as in the wiki, which feh-peeler shows: its paragraphs are separated by `<br><br>`, and most of the
    # line breaks, which only wrap the text to the width of the window of the game, are removed.
    module WikiText
      KEYWORD = '<br><br>【'
      NAME = /【[^】]*】/
      # a word cut at its hyphen, ex: "area-of-\neffect"
      HYPHEN = /(?<=[a-z]-)\n(?=[a-z])/
      # in this order, for each paragraph
      BREAKS = [
        # after the name of a keyword, before its definition
        [/\A(【[^】]*】)\n/, '\\1<br>'],
        # after the complete sentences at the start of a paragraph, ex: "Grants Res+5.\nInflicts Atk-3."
        # (but not inside parentheses, ex: "(That turn only.\nDoes not stack.)")
        [/\G((?:[^\n()]|\([^\n()]*\))+)(?<=\.|\.\)|\.")\n(?=[(A-Z])/, '\\1<br>'],
        # after a sentence on a short line, where the next word would have fitted, ex: "max 2)."
        [/^([^\n]{1,28})(?<=\.|\.\)|\.")\n(?=[(A-Z])/, '\\1<br>'],
        # before the effect of a weapon, ex: "...after combat.\nEffect:【Dagger ７】"
        [/\n(?=Effect: ?【)/, '<br>'],
        # around a line which frames a Style, ex: "――――― Wind Sword Style ―――――"
        [/\n(?=――)|(?<=――)\n/, '<br>'],
        # before the items of a list
        # (but not before a subtraction, ex: "(X = 16,\n- foe's max Special cooldown count value × 2")
        [/(?<=[:.]|\.\))\n *(?=- )/, '<br>'],
        # before the note which follows a list, ex: "- Foe initiates combat.\n(Once per combat)"
        [/(<br>- .*\.)\n(?=\()/m, '\\1<br>'],
        # the game does not put spaces around the keywords, nor in a list of stats ("Atk/Spd/Def/\nRes+5")
        [/\n *(?=【)|(?<=】)\n */, ''],
        [%r{(?<=/)\n *}, ''],
        [/\n */, ' '],
      ].freeze

      module_function

      def call(message)
        message.delete_prefix('$a').tr('’', "'").gsub(HYPHEN, '').split(/\n{2,}/).map do |paragraph|
          BREAKS.inject(paragraph) { |text, (pattern, replacement)| text.gsub(pattern, replacement) }
        end.join('<br><br>')
      end

      # the definitions of the keywords are at the end
      def parts(text, name = 'base')
        body, *keywords = text.split(KEYWORD)
        keywords.map! { |keyword| "【#{keyword}" }
        { name => body, "#{name}_keywords" => (keywords if keywords.any?) }.compact
      end

      # the names of the keywords a row of `skills-descriptions.json` uses without their definition
      # (the names must be the same, ex: 【Canto (２)】 is not 【Canto (2)】)
      def undefined_keywords(row)
        defined = row.values_at('base_keywords', 'upgrade_keywords').flatten.compact.map { |text| text[NAME] }
        row['full'].scan(NAME).uniq - defined
      end
    end
  end
end
