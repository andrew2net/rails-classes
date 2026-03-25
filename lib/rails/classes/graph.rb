# frozen_string_literal: true

require "set"

module Rails
  module Classes
    class Graph
      def initialize(configuration: ::Rails::Classes.configuration)
        @configuration = configuration
      end

      def build(analysis_result)
        nodes = analysis_result.nodes
        module_map = analysis_result.module_map
        node_ids = Set.new(nodes.map(&:id))
        edges = extract_edges(module_map, node_ids)

        {
          nodes: nodes.map(&:to_h),
          edges: edges.map(&:to_h),
          metadata: build_metadata(nodes)
        }
      end

      private

      def extract_edges(module_map, node_ids)
        edges = []

        module_map.each do |name, mod|
          extract_inheritance(mod, name, node_ids, edges)
          extract_includes(mod, name, node_ids, edges)
          extract_extends(mod, name, node_ids, edges)
        end

        edges
      end

      def extract_inheritance(mod, name, node_ids, edges)
        return unless mod.is_a?(Class) && mod.superclass
        return unless mod.superclass.name && node_ids.include?(mod.superclass.name)

        edges << Edge.new(source: name, target: mod.superclass.name, type: "inherits")
      end

      def extract_includes(mod, name, node_ids, edges)
        superclass_ancestors = mod.is_a?(Class) && mod.superclass ? mod.superclass.ancestors : []
        included = mod.ancestors - [mod] - superclass_ancestors

        included.each do |ancestor|
          next unless ancestor.name && node_ids.include?(ancestor.name)
          next if ancestor.is_a?(Class)

          edges << Edge.new(source: name, target: ancestor.name, type: "includes")
        end
      end

      def extract_extends(mod, name, node_ids, edges)
        extended_modules(mod).each do |ancestor|
          next unless ancestor.name && node_ids.include?(ancestor.name)

          edges << Edge.new(source: name, target: ancestor.name, type: "extends")
        end
      rescue TypeError
        # Some modules may not have a singleton class
      end

      def extended_modules(mod)
        superclass_sc = mod.is_a?(Class) && mod.superclass ? mod.superclass.singleton_class.ancestors : []
        (mod.singleton_class.ancestors - [mod.singleton_class] - superclass_sc).grep_v(Class)
      end

      def build_metadata(nodes)
        {
          generated_at: Time.now.utc.iso8601,
          node_count: nodes.size,
          class_count: nodes.count { |n| n.type == "class" },
          module_count: nodes.count { |n| n.type == "module" },
          rails_version: defined?(::Rails.version) ? ::Rails.version : nil
        }
      end
    end
  end
end
