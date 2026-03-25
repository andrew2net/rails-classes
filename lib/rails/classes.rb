# frozen_string_literal: true

require_relative "classes/version"
require_relative "classes/configuration"
require_relative "classes/node"
require_relative "classes/edge"
require_relative "classes/analyzer"
require_relative "classes/graph"
require_relative "classes/renderer"

module Rails
  module Classes
    class Error < StandardError; end

    class << self
      def configuration
        @configuration ||= Configuration.new
      end

      def configure
        yield(configuration)
      end

      def reset_configuration!
        @configuration = Configuration.new
      end

      def generate(output: nil)
        result = Analyzer.new.analyze
        graph_data = Graph.new.build(result)
        renderer = Renderer.new(graph_data: graph_data)
        renderer.render_to_file(output)
      end
    end
  end
end

require_relative "classes/railtie" if defined?(Rails::Railtie)
