# frozen_string_literal: true

module FehDataBuilder
  class Skills
    # What a skill requires (its downgrades), and what requires it (its upgrades).
    class Tree
      def initialize(skills)
        @downgrades = skills.to_h { |skill| [skill.id, skill.prerequisites] }
        @upgrades = skills.each_with_object({}) do |skill, upgrades|
          skill.prerequisites.each { |id| (upgrades[id] ||= []) << skill.id }
        end
      end

      def downgrades(id) = sorted(@downgrades[id])
      def upgrades(id) = sorted(@upgrades[id])

      # 1 for a skill without prerequisites
      def tier(id)
        (@tiers ||= {})[id] ||= 1 + @downgrades.fetch(id, []).map { |downgrade| tier(downgrade) }.max.to_i
      end

      private

      def sorted(ids) = (ids.uniq.sort if ids&.any?)
    end
  end
end
