# frozen_string_literal: true

RSpec.describe Rails::Classes::Renderer do
  let(:graph_data) do
    {
      nodes: [{ id: "User", type: "class" }],
      edges: [{ source: "User", target: "Base", type: "inherits" }],
      metadata: { generated_at: "2025-01-01T00:00:00Z", node_count: 1 }
    }
  end

  let(:renderer) { described_class.new(graph_data: graph_data) }

  describe "#render" do
    subject(:html) { renderer.render }

    it "returns HTML with DOCTYPE" do
      expect(html).to start_with("<!DOCTYPE html>")
    end

    it "includes the title" do
      expect(html).to include("Class Diagram")
    end

    it "embeds graph data as JSON" do
      expect(html).to include("window.__CLASSES_DATA__")
      expect(html).to include('"User"')
    end

    it "embeds config as JSON" do
      expect(html).to include("window.__CLASSES_CONFIG__")
    end

    it "escapes </ in JSON" do
      data_with_slash = {
        nodes: [{ id: "Foo</script>", type: "class" }],
        edges: [],
        metadata: {}
      }
      r = described_class.new(graph_data: data_with_slash)
      expect(r.render).not_to include("</script>Foo")
      expect(r.render).to include('<\\/script>')
    end

    it "includes D3.js" do
      expect(html).to include("d3")
    end

    it "includes app.js content" do
      expect(html).to include("__CLASSES_DATA__")
    end
  end

  describe "#render_to_file" do
    it "writes to the configured path" do
      Dir.mktmpdir do |dir|
        path = File.join(dir, "output.html")
        result = renderer.render_to_file(path)
        expect(result).to eq(path)
        expect(File.exist?(path)).to be true
        expect(File.read(path)).to start_with("<!DOCTYPE html>")
      end
    end

    it "creates parent directories" do
      Dir.mktmpdir do |dir|
        path = File.join(dir, "sub", "dir", "output.html")
        renderer.render_to_file(path)
        expect(File.exist?(path)).to be true
      end
    end

    it "uses configured output_path when no path given" do
      Dir.mktmpdir do |dir|
        Rails::Classes.configure { |c| c.output_path = File.join(dir, "diagram.html") }
        r = described_class.new(graph_data: graph_data)
        result = r.render_to_file
        expect(result).to eq(File.join(dir, "diagram.html"))
        expect(File.exist?(result)).to be true
      end
    end
  end
end
