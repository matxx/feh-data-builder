# frozen_string_literal: true

module FehSkillEffects
  module Description
    # `(This skill grants max of 【Great Talent】+20 for unit and 【Great Talent】+10 for allies.)`: a sentence of its
    # own, for all the effects of the skill => `max` and `max_allies` on each of them.
    module GreatTalent
      PLUS = '【Great Talent】 ?\\+'
      LIMIT = /\AThis skill grants max of ?#{PLUS}(?<max>\d+)(?: for unit and ?#{PLUS}(?<allies>\d+) for allies)?\.?\z/

      module_function

      def call(parsed)
        nodes = []
        NoteData.each_node(parsed['body']) { |node| nodes << node if node.is_a?(Hash) }
        limits = nodes.filter_map { |node| limits(node['text']) }.last
        nodes.each { |node| node.merge!(limits) if node['type'] == 'great_talent' } if limits
      end

      def limits(text)
        match = LIMIT.match(text) if text.is_a?(String)
        { 'max' => match[:max].to_i, 'max_allies' => match[:allies]&.to_i }.compact if match
      end
    end
  end
end
