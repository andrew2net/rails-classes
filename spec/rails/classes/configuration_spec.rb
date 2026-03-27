# frozen_string_literal: true

RSpec.describe Rails::Classes::Configuration do
  subject(:config) { described_class.new }

  describe "defaults" do
    it "sets output_path" do
      expect(config.output_path).to eq("docs/classes.html")
    end

    it "sets include_gems to false" do
      expect(config.include_gems).to be false
    end

    it "sets namespaces to empty array" do
      expect(config.namespaces).to eq([])
    end

    it "sets exclude to empty array" do
      expect(config.exclude).to eq([])
    end

    it "sets title" do
      expect(config.title).to eq("Class Diagram")
    end

    it "sets theme to :auto" do
      expect(config.theme).to eq(:auto)
    end

    it "sets namespace_group_level to 1" do
      expect(config.namespace_group_level).to eq(1)
    end
  end

  describe "setters" do
    it "allows setting output_path" do
      config.output_path = "tmp/diagram.html"
      expect(config.output_path).to eq("tmp/diagram.html")
    end

    it "allows setting include_gems" do
      config.include_gems = true
      expect(config.include_gems).to be true
    end

    it "allows setting namespaces" do
      config.namespaces = ["Admin"]
      expect(config.namespaces).to eq(["Admin"])
    end

    it "allows setting exclude" do
      config.exclude = ["ApplicationRecord"]
      expect(config.exclude).to eq(["ApplicationRecord"])
    end

    it "allows setting title" do
      config.title = "My Diagram"
      expect(config.title).to eq("My Diagram")
    end

    it "allows setting theme" do
      config.theme = :dark
      expect(config.theme).to eq(:dark)
    end

    it "allows setting namespace_group_level" do
      config.namespace_group_level = 2
      expect(config.namespace_group_level).to eq(2)
    end
  end
end
