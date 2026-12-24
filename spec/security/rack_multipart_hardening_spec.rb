# frozen_string_literal: true

require "rails_helper"
require "stringio"

RSpec.describe "Rack multipart hardening" do
  # Rack 3.2.5 calls Encoding.find for every unknown multipart charset and
  # searches $LOAD_PATH each time. A small unauthenticated POST can occupy a
  # Puma thread for seconds because Rack::MethodOverride parses the body first.
  it "runs a Rack release that patches the multipart charset DoS" do
    expect(Gem.loaded_specs.fetch("rack").version).to be >= Gem::Version.new("3.2.9")
  end

  it "parses unknown multipart charsets without a load-path search penalty" do
    boundary = "----mediatecaBound"
    charset_params = Array.new(2000) { |i| "charset=unknown#{i}" }.join(";")
    body = [
      "--#{boundary}",
      'Content-Disposition: form-data; name="x"',
      "Content-Type: text/plain;#{charset_params}",
      "",
      "ok",
      "--#{boundary}--",
      ""
    ].join("\r\n")

    env = {
      "REQUEST_METHOD" => "POST",
      "CONTENT_TYPE" => "multipart/form-data; boundary=#{boundary}",
      "CONTENT_LENGTH" => body.bytesize.to_s,
      "rack.input" => StringIO.new(body)
    }

    started = Process.clock_gettime(Process::CLOCK_MONOTONIC)
    params = Rack::Request.new(env).POST
    elapsed = Process.clock_gettime(Process::CLOCK_MONOTONIC) - started

    expect(params["x"]).to eq("ok")
    expect(elapsed).to be < 0.5
  end
end
