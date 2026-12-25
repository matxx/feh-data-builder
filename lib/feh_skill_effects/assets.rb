# frozen_string_literal: true

module FehSkillEffects
  # The JSON files of a feh-assets-json checkout.
  #
  # The checkout is `FEH_ASSETS_JSON` if set, else `feh-assets-json` next to this repo.
  class Assets
    DEFAULT_ROOT = File.expand_path('../../../feh-assets-json', __dir__)

    attr_reader :root

    def initialize(root = ENV.fetch('FEH_ASSETS_JSON', DEFAULT_ROOT))
      @root = root
    end

    # the English messages, by key
    def messages
      read('files/assets/USEN/Message/Data/*.json').to_h { |entry| [entry['key'], entry['value']] }
    end

    # the last definition of each skill, sorted by id
    def skills
      last = read('files/assets/Common/SRPG/Skill/*.json').to_h { |skill| [skill['id_tag'], skill] }
      last.values.sort_by { |skill| skill['id_tag'] }
    end

    # the skills learned by the `count` most recent heroes (highest `id_num`), with their refines
    def recent_skills(count)
      learned = recent_heroes(count).flat_map { |hero| hero['skills'].flatten.compact }.to_set
      skills.select { |skill| learned.include?(skill['id_tag']) || learned.include?(skill['refine_base']) }
            .to_set { |skill| skill['id_tag'] }
    end

    def recent_heroes(count)
      heroes = read('files/assets/Common/SRPG/Person/*.json').to_h { |hero| [hero['id_tag'], hero] }.values
      heroes.max_by(count) { |hero| hero['id_num'] }
    end

    private

    def read(pattern)
      files = Dir.glob(File.join(root, pattern))
      raise ArgumentError, "no #{pattern} in #{root}" if files.empty?

      files.sort.flat_map { |file| JSON.parse(File.read(file)) || [] }
    end
  end
end
