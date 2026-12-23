# frozen_string_literal: true

require "rails_helper"

RSpec.describe "Runtime security hardening", type: :request do
  describe "Ruby interpreter" do
    it "runs a 3.4 patch that includes the November 2026 case-conversion fixes" do
      expect(Gem::Version.new(RUBY_VERSION)).to be >= Gem::Version.new("3.4.13")
    end

    it "loads Rack::MethodOverride, which upcases the multipart _method param" do
      middleware = Rails.application.middleware.map(&:klass)

      expect(Rails.application.config.api_only).to be(false)
      expect(middleware).to include(Rack::MethodOverride)
    end
  end

  describe "Action Cable websocket-driver" do
    it "locks websocket-driver at a release that disables draft-75/76" do
      version = Gem.loaded_specs.fetch("websocket-driver").version

      expect(version).to be >= Gem::Version.new("0.9.2")
    end

    it "mounts /cable for unauthenticated WebSocket upgrades" do
      paths = Rails.application.routes.routes.map { |route| route.path.spec.to_s }

      expect(Rails.application.config.action_cable.mount_path).to eq("/cable")
      expect(paths).to include("/cable")
    end

    it "rejects a draft-75 handshake instead of speaking the vulnerable parser" do
      socket = DraftHandshakeSocket.new
      driver = WebSocket::Driver.rack(socket)
      driver.start

      expect(driver).to be_a(WebSocket::Driver::Hybi)
      expect(socket.written).to include("400")
    end
  end

  class DraftHandshakeSocket
    attr_reader :env, :written

    def initialize
      @written = +""
      @env = {
        "REQUEST_METHOD" => "GET",
        "HTTP_CONNECTION" => "Upgrade",
        "HTTP_UPGRADE" => "websocket",
        "HTTP_HOST" => "www.example.com",
        "PATH_INFO" => "/cable",
        "rack.url_scheme" => "http"
      }
    end

    def write(data)
      @written << data.to_s
    end
  end
end
