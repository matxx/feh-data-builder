# frozen_string_literal: true

module FehSkillEffects
  # How much of the descriptions the parser understands.
  #
  # A sentence is understood when none of its nodes is left as text (notes aside); a skill when all its
  # sentences are. Unknown parts are counted per kind, by distinct description.
  class Coverage
    KINDS = { 'if' => 'condition', 'notes' => 'note', 'target' => 'target', 'effects' => 'effect',
              'also' => 'effect', 'variables' => 'variable', }.freeze

    attr_reader :sentences, :understood, :skills, :skills_understood, :unknown

    def initialize(entries)
      @sentences = @understood = @skills = @skills_understood = 0
      @unknown = Hash.new { |hash, kind| hash[kind] = Hash.new(0) }
      count(entries)
    end

    private

    def count(entries)
      seen = {}
      entries.each do |entry|
        text = entry['description']
        ok = seen.fetch(text) { seen[text] = understood?(entry['effects']) }
        @skills += 1
        @skills_understood += 1 if ok
      end
    end

    def understood?(parsed)
      parsed['body'].flatten.map { |sentence| sentence_understood?(sentence) }.all?
    end

    def sentence_understood?(node)
      @sentences += 1
      ok = true
      walk(node, 'effect') do |kind, text|
        next if kind == 'note'

        ok = false
        @unknown[kind][text] += 1
      end
      @understood += 1 if ok
      ok
    end

    def walk(node, kind, &)
      case node
      when Array then node.each { |child| walk(child, kind, &) }
      when Hash
        node.each { |key, value| walk(value, KINDS.fetch(key, kind), &) }
        yield(kind, node['text']) if node['type'] == 'text' || node['who'] == 'text'
      end
    end
  end
end
