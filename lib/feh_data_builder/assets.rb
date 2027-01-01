# frozen_string_literal: true

module FehDataBuilder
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
      @messages ||= read('files/assets/USEN/Message/Data/*.json').to_h { |entry| [entry['key'], entry['value']] }
    end

    # those of the menus, which come with the application instead of its updates
    def menu_messages
      @menu_messages ||= read('files/assets/USEN/Message/Menu/*.json').to_h { |entry| [entry['key'], entry['value']] }
    end

    # the last definition of each skill, sorted by id
    def skills
      @skills ||= records('Skill').sort_by { |skill| skill['id_tag'] }
    end

    # the last definition of each record of a folder of `Common/SRPG`: `Person`, `Enemy`, `StageScenario`...
    def records(kind)
      read("files/assets/Common/SRPG/#{kind}/*.json").to_h { |record| [record['id_tag'], record] }.values
    end

    # the records of each file of a folder of `Common/SRPG`: a file per update, except those merged by the game
    def updates(kind)
      files("files/assets/Common/SRPG/#{kind}/*.json").map { |file| JSON.parse(File.read(file)) || [] }
    end

    # [[name of the file, record]]: the captain skills, in the order of the game
    def captain_skills
      files = files("files/assets/Common/SRPG/#{CaptainSkills::FOLDER}/*.json")
      files.flat_map { |file| JSON.parse(File.read(file)).map { |record| [File.basename(file, '.json'), record] } }
    end

    # the resplendent costumes
    def costumes = read('files/assets/Common/SubscriptionCostume/*.json')

    # by points gained from level 1 to 40, then by vector: the n-th bit tells whether the stat increases when reaching
    # the level n
    def growth_vectors
      vectors = JSON.parse(File.read(File.join(root, 'files/assets/Common/SRPG/Grow.json')))
      raise ArgumentError, 'new kind of growth vectors' unless vectors.map(&:size) == [64] * 40

      vectors
    end

    # the maps by id, sorted; those which are only in the extras of the repo included
    def maps
      files = Dir.glob(File.join(root, '{extras,files/assets/Common}/SRPGMap/*.json'))
      raise ArgumentError, "no maps in #{root}" if files.empty?

      files.to_h { |file| [File.basename(file, '.json'), file] }.sort.to_h
           .transform_values { |file| JSON.parse(File.read(file)) }
    end

    # the skills learned by the `count` most recent heroes (highest `id_num`), with their refines
    def recent_skills(count)
      learned = recent_heroes(count).flat_map { |hero| hero['skills'].flatten.compact }.to_set
      skills.select { |skill| learned.include?(skill['id_tag']) || learned.include?(skill['refine_base']) }
            .to_set { |skill| skill['id_tag'] }
    end

    def recent_heroes(count)
      records('Person').max_by(count) { |hero| hero['id_num'] }
    end

    private

    def read(pattern) = files(pattern).flat_map { |file| JSON.parse(File.read(file)) || [] }

    def files(pattern)
      files = Dir.glob(File.join(root, pattern))
      raise ArgumentError, "no #{pattern} in #{root}" if files.empty?

      files.sort
    end
  end
end
