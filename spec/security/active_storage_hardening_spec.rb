# frozen_string_literal: true

require "rails_helper"
require "vips"

RSpec.describe "Active Storage hardening" do
  # Rails 8.1.3 processes untrusted uploads with libvips unfuzzed loaders and
  # hands attacker-controlled tempfile extensions to ffprobe/ffmpeg.
  it "runs a Rails release that patches the Active Storage processing CVEs" do
    expect(Rails.gem_version).to be >= Gem::Version.new("8.1.4.1")
  end

  it "uses libvips for Active Storage image processing" do
    expect(Rails.application.config.active_storage.variant_processor).to eq(:vips)
    expect(ActiveStorage::VIPS_AVAILABLE).to be(true)
  end

  it "blocks untrusted libvips loaders after boot" do
    expect(Vips).to respond_to(:block_untrusted)

    bmp = [
      0x42, 0x4D, 0x3A, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x36, 0x00, 0x00, 0x00,
      0x28, 0x00, 0x00, 0x00, 0x01, 0x00, 0x00, 0x00, 0x01, 0x00, 0x00, 0x00, 0x01, 0x00, 0x18, 0x00,
      0x00, 0x00, 0x00, 0x00, 0x04, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00,
      0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0xFF, 0x00, 0x00, 0x00
    ].pack("C*")

    Tempfile.create([ "untrusted", ".bmp" ]) do |file|
      file.binmode
      file.write(bmp)
      file.flush

      expect { Vips::Image.new_from_file(file.path) }.to raise_error(Vips::Error, /not a known file format/)
    end
  end

  it "restricts ffprobe/ffmpeg to the Active Storage format whitelist" do
    whitelist = Rails.application.config.active_storage.ffmpeg_allowed_formats

    expect(whitelist).to include("mov", "avi", "mp3", "wav", "aac")
    expect(ActiveStorage.ffmpeg_format_whitelist_arguments).to eq([ "-format_whitelist", whitelist.join(",") ])
  end
end
