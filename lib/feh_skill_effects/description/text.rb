# frozen_string_literal: true

module FehSkillEffects
  module Description
    # Clean-up and segmentation of an in-game skill description (`MSID_H_*` message).
    #
    # The game text carries a `$a` style prefix, full-width digits, and line breaks
    # that only wrap the text to the width of the skill window. Paragraphs are separated
    # by an empty line; the closing paragraphs that start with `【Term】` define the
    # keywords used above them.
    module Text
      # what is between the two lines of a Style, blank lines included, is one paragraph
      STYLE = /^―{2,} [^\n]+ ―{2,}$.*?^―{2,}$/m

      # the game puts spaces around some keywords only (`grants【Dodge】to unit`): here all of them have some
      KEYWORD_EDGE = /(?<=[a-zA-Z,;)])(?=【)|(?<=】)(?=[a-zA-Z(])/

      STEPS = { '(' => 1, '【' => 1, ')' => -1, '】' => -1 }.freeze

      module_function

      def normalize(text)
        text.delete_prefix('$a').tr('０-９’“”', %(0-9'"")).delete("\r").tr("\u00a0", ' ').gsub(KEYWORD_EDGE, ' ')
      end

      # => { body: [paragraph, ...], glossary: { term => definition } }
      # A definition can hold several paragraphs: the ones after a `【Term】` paragraph belong to it.
      def segment(text)
        result = { body: [], glossary: {} }
        term = nil
        normalize(text).gsub(STYLE) { |style| style.squeeze("\n") }.split(/\n{2,}/).each do |paragraph|
          if paragraph =~ /\A【([^】]+)】\n(.*)\z/m
            term = ::Regexp.last_match(1)
            result[:glossary][term] = unwrap(::Regexp.last_match(2))
          elsif term
            result[:glossary][term] = "#{result[:glossary][term]} #{unwrap(paragraph)}"
          else
            result[:body] << unwrap(paragraph)
          end
        end
        result
      end

      # Join the wrapped lines of a paragraph, keeping the lines of a Style frame.
      def unwrap(paragraph)
        lines = paragraph.split("\n").map(&:strip).reject(&:empty?)
        lines.inject do |text, line|
          separator = if line.start_with?('―') || text.end_with?('―', ':') then "\n"
                      # a word cut at its hyphen (`area-of-` / `effect`), or a list of stats (`Atk/Spd/` / `Def/Res`)
                      elsif text.match?(%r{[a-z]-\z|/\z}) then ''
                      else ' '
                      end
          "#{text}#{separator}#{line}"
        end.to_s
      end

      # Split a paragraph into sentences, on the periods outside parentheses and brackets.
      def sentences(paragraph)
        split_top_level(paragraph, /\.(?=\s|\z)/, keep: true)
      end

      # Split `text` on `separator` where it is not inside parentheses or brackets.
      # `keep` leaves the separator at the end of each part.
      def split_top_level(text, separator, keep: false)
        parts = []
        start = 0
        each_top_level_match(text, separator) do |match|
          parts << text[start...(keep ? match.end(0) : match.begin(0))]
          start = match.end(0)
        end
        parts << text[start..]
        parts.map(&:strip).reject(&:empty?)
      end

      def each_top_level_match(text, separator)
        depths = depth_map(text)
        position = 0
        while (match = separator.match(text, position))
          break if match.end(0) == match.begin(0) && match.begin(0) >= text.size

          yield match if depths[match.begin(0)].zero?
          position = [match.end(0), match.begin(0) + 1].max
        end
      end

      # Bracket depth before each character of `text`; a text in double quotes is one level deeper.
      def depth_map(text)
        steps = quote_steps(text)
        depth = 0
        text.each_char.with_index.map do |char, index|
          step = steps[index] || STEPS.fetch(char, 0)
          depth -= 1 if step.negative?
          current = depth
          depth += 1 if step.positive?
          current.clamp(0..)
        end << depth
      end

      # => { index of a double quote => 1 (opens) or -1 (closes) }; none when one is missing
      def quote_steps(text)
        indexes = text.each_char.with_index.filter_map { |char, index| index if char == '"' }
        return {} if indexes.size.odd?

        indexes.each_with_index.to_h { |index, rank| [index, rank.even? ? 1 : -1] }
      end

      # Remove the parenthesized groups that end `text`: => [text, [group, ...]]
      def strip_trailing_groups(text)
        groups = []
        text = text.strip
        while text.end_with?(')')
          open = matching_open(text)
          break unless open&.positive?

          groups.unshift(text[(open + 1)...-1])
          text = text[0...open].rstrip
        end
        [text, groups]
      end

      # index of the parenthesis that closes the one opening `text`
      def closing_paren(text)
        depth = 0
        text.each_char.with_index do |char, index|
          depth += 1 if char == '('
          depth -= 1 if char == ')'
          return index if depth.zero?
        end
        nil
      end

      def matching_open(text)
        depth = 0
        (text.size - 1).downto(0) do |index|
          depth += 1 if text[index] == ')'
          depth -= 1 if text[index] == '('
          return index if depth.zero?
        end
        nil
      end
    end
  end
end
