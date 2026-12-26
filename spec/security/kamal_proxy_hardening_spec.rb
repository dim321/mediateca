# frozen_string_literal: true

require "rails_helper"
require "kamal"

RSpec.describe "Kamal proxy hardening" do
  let(:deploy_config) { Rails.root.join("config/deploy.yml").read }
  let(:locked_kamal_version) do
    Gem::Version.new(Bundler.load.specs.find { |spec| spec.name == "kamal" }.version)
  end
  let(:default_proxy_version) { Kamal::Configuration::Proxy::Run::MINIMUM_VERSION }

  it "locks Kamal to a release that boots a timeout-protected kamal-proxy" do
    expect(locked_kamal_version).to be >= Gem::Version.new("2.13.0")
  end

  it "defaults the proxy image to a release with client timeouts" do
    expect(Gem::Version.new(default_proxy_version.delete_prefix("v"))).to be >= Gem::Version.new("0.10.5")
  end

  it "keeps production traffic on Kamal proxy and does not pin a vulnerable proxy image" do
    expect(deploy_config).to match(/^proxy:/)
    expect(deploy_config).to match(/host:\s*mediateca\.store/)
    expect(deploy_config).not_to match(/version:\s*v0\.(?:9(?:\.\d+)?|10\.[0-4])\b/)
  end
end
