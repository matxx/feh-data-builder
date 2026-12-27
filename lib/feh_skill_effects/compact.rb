# frozen_string_literal: true

module FehSkillEffects
  # The effects alone, for a browser: skills which share a description share its entry, and the definitions of the
  # statuses are written once.
  #
  # `plain` are the ids of the skills without any effect: their `body` is empty, so that a reader can tell them from a
  # skill it does not have the effects of yet.
  #
  # => { 'definitions' => [[term, body], ...], 'effects' => [{ 'body' => ..., 'glossary' => [index, ...] }, ...],
  #      'skills' => { id => index in effects } }
  module Compact
    module_function

    def call(entries, plain = [])
      definitions = indexes
      effects = indexes
      skills = entries.to_h { |entry| [entry['id'], effects[shared(entry['effects'], definitions)]] }
      plain.each { |id| skills[id] = effects[{ 'body' => [] }] }
      { 'definitions' => definitions.keys, 'effects' => effects.keys, 'skills' => skills }
    end

    # the index of each new key, in order
    def indexes
      Hash.new { |hash, key| hash[key] = hash.size }
    end

    def shared(effects, definitions)
      glossary = (effects['glossary'] || {}).map { |definition| definitions[definition] }
      { 'body' => effects['body'], **(glossary.any? ? { 'glossary' => glossary } : {}) }
    end
  end
end
