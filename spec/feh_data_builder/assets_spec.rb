# frozen_string_literal: true

require 'spec_helper'
require 'tmpdir'
require 'fileutils'

RSpec.describe FehDataBuilder::Assets do
  describe '#growth_vectors' do
    def read(vectors)
      Dir.mktmpdir do |root|
        folder = File.join(root, 'files/assets/Common/SRPG')
        FileUtils.mkdir_p(folder)
        File.write(File.join(folder, 'Grow.json'), JSON.dump(vectors))
        described_class.new(root).growth_vectors
      end
    end

    it 'reads 64 vectors for each growth' do
      vectors = Array.new(40) { |growth| Array.new(64, 2 * growth) }
      expect(read(vectors)).to eq(vectors)
    end

    it 'refuses another shape' do
      expect { read(Array.new(41) { Array.new(64, 0) }) }.to raise_error(ArgumentError, /growth vectors/)
    end
  end
end
