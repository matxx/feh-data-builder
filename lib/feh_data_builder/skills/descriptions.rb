# frozen_string_literal: true

module FehDataBuilder
  class Skills
    # The rows of `skills-descriptions.json`: `full` is what the game shows, `base` is without the definitions of the
    # keywords (`base_keywords`). For a refine, `base` is the weapon, and `upgrade` is the effect it adds.
    class Descriptions
      # records: all the skills, by id
      def initialize(records:, messages:)
        @records = records
        @messages = messages
      end

      # nil without description
      def call(skill)
        weapon = text(skill.tag)
        effect = text(skill.effect_tag)
        full = [weapon, effect].compact.join('<br><br>')
        return if full.empty?

        { 'id' => skill.id, 'full' => full,
          **(skill.base_id && effect ? refined(weapon, effect) : WikiText.parts(full)), }
      end

      # tag: the record which describes the skill of a duo, harmonized or emblem hero
      def custom(id, tag)
        full = text(tag)
        { 'id' => id, 'full' => full, **WikiText.parts(full) }
      end

      private

      def refined(weapon, effect) = { **WikiText.parts(weapon.to_s), **WikiText.parts(effect, 'upgrade') }

      def text(tag)
        message = tag && @messages[@records[tag]&.description_key]
        message && WikiText.call(message)
      end
    end
  end
end
