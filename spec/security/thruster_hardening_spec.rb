# frozen_string_literal: true

require "rails_helper"
require "thruster"

RSpec.describe "Thruster cache hardening" do
  let(:dockerfile) { Rails.root.join("Dockerfile").read }

  it "pins Thruster to a release that treats cache keys as full request identities" do
    expect(Gem::Version.new(Thruster::VERSION)).to be >= Gem::Version.new("0.1.30")
  end

  it "starts the production process through Thruster" do
    expect(dockerfile).to include('CMD ["./bin/thrust", "./bin/rails", "server"]')
  end

  it "keeps the Active Storage proxy route that returns a public cacheable response" do
    expect(Rails.application.routes.url_helpers).to respond_to(:rails_service_blob_proxy_path)
  end
end
