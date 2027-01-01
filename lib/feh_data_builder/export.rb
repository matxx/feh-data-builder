# frozen_string_literal: true

module FehDataBuilder
  # Build the entries of `skill-effects.json`, one per skill that has a description, then the captain skills:
  # - `id`: the internal id of the skill (`SID_...`, or `CAPTAIN_...`);
  # - `description`: the in-game text (`USEN/Message/Data`, key `MSID_H_...`);
  # - `effects`: the parsed sentences, with `text` nodes where the text is not understood yet;
  # - `simplified`: the effects rendered as a short bullet list with `{icon}` placeholders;
  # - `check`: how many numbers of `effects` the skill record confirms (see `Description::Check`).
  class Export
    def initialize(assets = Assets.new)
      @assets = assets
    end

    def data = skills + CaptainSkills.new(@assets).effects

    # without the captain skills
    def skills
      messages = @assets.messages
      records = @assets.skills
      by_id = records.to_h { |skill| [skill['id_tag'], skill] }
      parsed = {}
      records.filter_map do |skill|
        text = messages[skill['desc_id']]
        next unless text

        entry(skill, text, parsed[text] ||= Description.parse(text), by_id[skill['refine_base']])
      end
    end

    # the ids of the skills with an empty description: they have no effect (a missing one says nothing about them)
    def plain
      messages = @assets.messages
      records = @assets.skills.select { |skill| messages.fetch(skill['desc_id'], '').nil? }
      records.map { |skill| skill['id_tag'] }
    end

    private

    def entry(skill, text, parsed, base)
      { 'id' => skill['id_tag'], 'description' => text, 'effects' => parsed,
        'simplified' => Description::Renderer.render(parsed),
        'check' => Description::Check.call(parsed, skill, base), }
    end
  end
end
