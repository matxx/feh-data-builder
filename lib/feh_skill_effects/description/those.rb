# frozen_string_literal: true

module FehSkillEffects
  module Description
    # `inflicts Atk-7 on foes within 3 spaces, and inflicts【Guard】on those foes`: `those foes` has the target of the
    # effect before it, in the same sentence or in the one before when it has no condition.
    module Those
      NAMES = {
        'those_foes' => %w[foes nearest_foes], 'those_allies' => %w[allies], 'unit_and_those_allies' => %w[allies],
        'those_units' => %w[allies foes nearest_foes], 'that_ally' => %w[ally],
      }.freeze

      module_function

      def call(parsed)
        [*parsed['body'], *parsed['glossary'].values].each { |paragraph| paragraph(paragraph) }
        parsed
      end

      def paragraph(sentences)
        last = nil
        sentences.each do |sentence|
          paragraph(sentence['body']) if sentence.is_a?(Hash) && sentence['style']
          last = sentence(sentence, last)
        end
      end

      # => the last target, for the next sentence
      def sentence(node, last)
        return unless node.is_a?(Hash) && node['effects'] && !node['for']

        last = nil if node['timing']
        last = area_of(node['if']) || last
        found = effects(node, last)
        found unless node['if']
      end

      # `if any foes within 3 rows or 3 columns centered on unit have Res < unit's Res+5, ... on those foes`
      def area_of(condition)
        return unless condition && condition['type'] == 'foe_in_area_stat'

        { 'who' => 'foes', 'rows' => condition['rows'], 'columns' => condition['rows'],
          'filter' => condition.slice('stat', 'op', 'plus'), }
      end

      def effects(clause, last)
        last = area_of(clause['if']) || last
        [*clause['effects'], *clause['also']].each do |effect|
          next last = effects(effect, last) if effect['effects']

          target = effect['target']
          next unless target

          effect['target'] = target = resolve(target, last)
          last = target if group?(target)
        end
        last
      end

      def group?(target)
        NAMES.values.flatten.uniq.include?(target['who']) && !target.key?('scope') && !target.key?('when')
      end

      def resolve(target, last)
        return target unless last && refers?(target, last)

        copy = Marshal.load(Marshal.dump(last))
        case target['who']
        when 'unit_and_those_allies' then copy.merge('include' => 'unit')
        when 'those_allies' then copy.except('include')
        else copy
        end
      end

      def refers?(target, last)
        return false unless target.size == 1 && NAMES[target['who']]&.include?(last['who'])

        # the one ally named before, not any
        target['who'] != 'that_ally' || last.key?('highest')
      end
    end
  end
end
