# frozen_string_literal: true

RSpec.describe Rails::Classes::Node do
  describe "#to_h" do
    it "includes id and type" do
      node = described_class.new(id: "User", type: "class")
      expect(node.to_h).to eq({ id: "User", type: "class" })
    end

    it "includes namespace when non-empty" do
      node = described_class.new(id: "Admin::User", type: "class", namespace: ["Admin"])
      expect(node.to_h).to eq({ id: "Admin::User", type: "class", namespace: ["Admin"] })
    end

    it "omits namespace when empty" do
      node = described_class.new(id: "User", type: "class", namespace: [])
      expect(node.to_h).not_to have_key(:namespace)
    end

    it "includes file when present" do
      node = described_class.new(id: "User", type: "class", file: "app/models/user.rb")
      expect(node.to_h[:file]).to eq("app/models/user.rb")
    end

    it "omits file when nil" do
      node = described_class.new(id: "User", type: "class")
      expect(node.to_h).not_to have_key(:file)
    end

    it "distinguishes class from module type" do
      class_node = described_class.new(id: "User", type: "class")
      module_node = described_class.new(id: "Auditable", type: "module")
      expect(class_node.to_h[:type]).to eq("class")
      expect(module_node.to_h[:type]).to eq("module")
    end
  end
end
