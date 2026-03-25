# frozen_string_literal: true

require_relative "../../fixtures/sample_classes"

RSpec.describe Rails::Classes::Graph do
  let(:graph) { described_class.new }

  let(:nodes) do
    [
      Rails::Classes::Node.new(id: "SampleApp::Base", type: "class", namespace: ["SampleApp"]),
      Rails::Classes::Node.new(id: "SampleApp::User", type: "class", namespace: ["SampleApp"]),
      Rails::Classes::Node.new(id: "SampleApp::Post", type: "class", namespace: ["SampleApp"]),
      Rails::Classes::Node.new(id: "SampleApp::Comment", type: "class", namespace: ["SampleApp"]),
      Rails::Classes::Node.new(id: "SampleApp::Auditable", type: "module", namespace: ["SampleApp"]),
      Rails::Classes::Node.new(id: "SampleApp::Searchable", type: "module", namespace: ["SampleApp"])
    ]
  end

  let(:module_map) do
    {
      "SampleApp::Base" => SampleApp::Base,
      "SampleApp::User" => SampleApp::User,
      "SampleApp::Post" => SampleApp::Post,
      "SampleApp::Comment" => SampleApp::Comment,
      "SampleApp::Auditable" => SampleApp::Auditable,
      "SampleApp::Searchable" => SampleApp::Searchable
    }
  end

  let(:analysis_result) do
    Rails::Classes::AnalysisResult.new(nodes: nodes, module_map: module_map)
  end

  describe "#build" do
    subject(:result) { graph.build(analysis_result) }

    it "returns nodes, edges, and metadata" do
      expect(result).to have_key(:nodes)
      expect(result).to have_key(:edges)
      expect(result).to have_key(:metadata)
    end

    it "generates inheritance edges" do
      inherits = result[:edges].select { |e| e[:type] == "inherits" }
      sources_targets = inherits.map { |e| [e[:source], e[:target]] }
      expect(sources_targets).to include(["SampleApp::User", "SampleApp::Base"])
      expect(sources_targets).to include(["SampleApp::Post", "SampleApp::Base"])
    end

    it "generates include edges" do
      includes = result[:edges].select { |e| e[:type] == "includes" }
      sources_targets = includes.map { |e| [e[:source], e[:target]] }
      expect(sources_targets).to include(["SampleApp::Post", "SampleApp::Auditable"])
    end

    it "generates extend edges" do
      extends = result[:edges].select { |e| e[:type] == "extends" }
      sources_targets = extends.map { |e| [e[:source], e[:target]] }
      expect(sources_targets).to include(["SampleApp::Comment", "SampleApp::Searchable"])
    end

    it "does not generate edges to nodes outside the graph" do
      all_ids = Set.new(result[:nodes].map { |n| n[:id] })
      result[:edges].each do |edge|
        expect(all_ids).to include(edge[:source])
        expect(all_ids).to include(edge[:target])
      end
    end

    it "does not attribute inherited includes to child class" do
      # Post includes Auditable directly.
      # Comment also includes Auditable directly.
      # User does NOT include Auditable — it only inherits from Base.
      includes = result[:edges].select { |e| e[:type] == "includes" }
      user_includes = includes.select { |e| e[:source] == "SampleApp::User" }
      expect(user_includes.map { |e| e[:target] }).not_to include("SampleApp::Auditable")
    end

    it "includes metadata" do
      expect(result[:metadata][:node_count]).to eq(6)
      expect(result[:metadata][:class_count]).to eq(4)
      expect(result[:metadata][:module_count]).to eq(2)
      expect(result[:metadata]).to have_key(:generated_at)
    end
  end
end
