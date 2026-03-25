# frozen_string_literal: true

RSpec.describe Rails::Classes::Edge do
  describe "#to_h" do
    it "serializes an inherits edge" do
      edge = described_class.new(source: "User", target: "Base", type: "inherits")
      expect(edge.to_h).to eq({ source: "User", target: "Base", type: "inherits" })
    end

    it "serializes an includes edge" do
      edge = described_class.new(source: "Post", target: "Auditable", type: "includes")
      expect(edge.to_h).to eq({ source: "Post", target: "Auditable", type: "includes" })
    end

    it "serializes an extends edge" do
      edge = described_class.new(source: "Post", target: "Searchable", type: "extends")
      expect(edge.to_h).to eq({ source: "Post", target: "Searchable", type: "extends" })
    end
  end

  describe "readers" do
    it "exposes source, target, and type" do
      edge = described_class.new(source: "A", target: "B", type: "inherits")
      expect(edge.source).to eq("A")
      expect(edge.target).to eq("B")
      expect(edge.type).to eq("inherits")
    end
  end
end
