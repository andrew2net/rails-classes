# frozen_string_literal: true

require_relative "../../fixtures/sample_classes"

RSpec.describe Rails::Classes::Analyzer do
  let(:analyzer) { described_class.new }
  let(:fixture_path) { File.expand_path("../../fixtures/sample_classes.rb", __dir__) }
  let(:fixture_dir) { File.dirname(fixture_path) }

  before do
    # Stub Rails.application with config.eager_load_paths pointing to fixtures dir
    rails_config = double("Rails.config", eager_load_paths: [fixture_dir])
    rails_app = double("Rails.application", eager_load!: nil, config: rails_config)
    rails_root = double("Rails.root", to_s: fixture_dir)
    allow(Rails).to receive(:application).and_return(rails_app)
    allow(Rails).to receive(:root).and_return(rails_root)

    # Stub ObjectSpace to yield only our fixture modules
    allow(ObjectSpace).to receive(:each_object).with(Module) do |&block|
      [
        SampleApp::Base,
        SampleApp::User,
        SampleApp::Post,
        SampleApp::Comment,
        SampleApp::Auditable,
        SampleApp::Searchable,
        SampleApp::Admin::Dashboard,
        SampleApp
      ].each(&block)
    end
  end

  describe "#analyze" do
    it "returns an AnalysisResult" do
      result = analyzer.analyze
      expect(result).to be_a(Rails::Classes::AnalysisResult)
    end

    it "collects named modules and classes" do
      result = analyzer.analyze
      ids = result.nodes.map(&:id)
      expect(ids).to include("SampleApp::Base", "SampleApp::User", "SampleApp::Post")
      expect(ids).to include("SampleApp::Auditable", "SampleApp::Searchable")
      expect(ids).to include("SampleApp")
    end

    it "correctly identifies classes vs modules" do
      result = analyzer.analyze
      user_node = result.nodes.find { |n| n.id == "SampleApp::User" }
      auditable_node = result.nodes.find { |n| n.id == "SampleApp::Auditable" }
      expect(user_node.type).to eq("class")
      expect(auditable_node.type).to eq("module")
    end

    it "extracts namespace" do
      result = analyzer.analyze
      dashboard_node = result.nodes.find { |n| n.id == "SampleApp::Admin::Dashboard" }
      expect(dashboard_node.namespace).to eq(%w[SampleApp Admin])
    end

    it "populates module_map" do
      result = analyzer.analyze
      expect(result.module_map["SampleApp::User"]).to eq(SampleApp::User)
      expect(result.module_map["SampleApp::Auditable"]).to eq(SampleApp::Auditable)
    end

    context "with namespace filter" do
      before do
        Rails::Classes.configure { |c| c.namespaces = ["SampleApp::Admin"] }
      end

      it "only includes matching namespaces" do
        result = analyzer.analyze
        ids = result.nodes.map(&:id)
        expect(ids).to include("SampleApp::Admin::Dashboard")
        expect(ids).not_to include("SampleApp::User")
      end
    end

    context "with exclude filter" do
      before do
        Rails::Classes.configure { |c| c.exclude = ["SampleApp::User"] }
      end

      it "excludes specified classes" do
        result = analyzer.analyze
        ids = result.nodes.map(&:id)
        expect(ids).not_to include("SampleApp::User")
        expect(ids).to include("SampleApp::Post")
      end
    end

    context "with wildcard exclude" do
      before do
        Rails::Classes.configure { |c| c.exclude = ["SampleApp::Admin*"] }
      end

      it "excludes matching wildcard patterns" do
        result = analyzer.analyze
        ids = result.nodes.map(&:id)
        expect(ids).not_to include("SampleApp::Admin::Dashboard")
        expect(ids).to include("SampleApp::User")
      end
    end
  end
end
