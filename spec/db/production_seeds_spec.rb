# frozen_string_literal: true

require "rails_helper"

RSpec.describe "Production database seeding" do
  describe "db:prepare configuration" do
    it "does not auto-seed the primary production database" do
      primary = ActiveRecord::Base.configurations.configs_for(env_name: "production", name: "primary")

      expect(primary).to be_present
      expect(primary.seeds?).to be(false)
    end

    it "still seeds the primary database outside production" do
      development = ActiveRecord::Base.configurations.configs_for(env_name: "development", name: "primary")
      test = ActiveRecord::Base.configurations.configs_for(env_name: "test", name: "primary")

      expect(development.seeds?).to be(true)
      expect(test.seeds?).to be(true)
    end
  end

  describe "db/seeds.rb" do
    it "returns before creating demo records when Rails.env is production" do
      source = Rails.root.join("db/seeds.rb").read
      production_guard = source.index("if Rails.env.production?")
      first_user_write = source.index("User.find_or_create_by!")

      expect(production_guard).to be_present
      expect(first_user_write).to be_present
      expect(production_guard).to be < first_user_write
      expect(source).to include("return")
    end

    it "does not create users when loaded in production" do
      allow(Rails.env).to receive(:production?).and_return(true)

      expect do
        load Rails.root.join("db/seeds.rb")
      end.not_to change(User, :count)
    end
  end
end
