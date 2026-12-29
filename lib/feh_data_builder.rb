# frozen_string_literal: true

require 'date'
require 'json'
require 'zeitwerk'

# Typed model of the effects of Fire Emblem Heroes skills, parsed from their English descriptions.
module FehDataBuilder
  def self.loader
    @loader ||= Zeitwerk::Loader.for_gem
  end
end

FehDataBuilder.loader.setup
