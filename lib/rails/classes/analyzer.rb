# frozen_string_literal: true

module Rails
  module Classes
    AnalysisResult = Struct.new(:nodes, :module_map, keyword_init: true)

    class Analyzer
      def initialize(configuration: ::Rails::Classes.configuration)
        @configuration = configuration
      end

      def analyze
        eager_load!
        modules = collect_modules
        modules = filter(modules)
        nodes = modules.map { |mod| build_node(mod) }
        module_map = modules.to_h { |mod| [mod.name, mod] }
        AnalysisResult.new(nodes: nodes, module_map: module_map)
      end

      private

      def eager_load!
        return unless defined?(::Rails.application) && ::Rails.application

        if defined?(::Rails.autoloaders) && ::Rails.autoloaders.respond_to?(:main)
          eager_load_via_zeitwerk!
        else
          ::Rails.application.eager_load!
        end
      end

      def eager_load_via_zeitwerk!
        loader = ::Rails.autoloaders.main
        if loader.respond_to?(:eager_load)
          loader.eager_load
        else
          ::Rails.application.eager_load!
        end
      rescue StandardError, LoadError => e
        warn "[rails-classes] Zeitwerk eager_load failed (#{e.class}: #{e.message}), " \
             "trying Rails.application.eager_load!"
        ::Rails.application.eager_load!
      end

      def collect_modules
        result = []
        ObjectSpace.each_object(Module) { |mod| result << mod }
        result
      end

      def filter(modules)
        modules.select { |mod| include_module?(mod) }
      end

      def include_module?(mod)
        return false unless mod.name
        return false if @configuration.exclude.any? { |pattern| matches_pattern?(mod.name, pattern) }
        return false unless namespace_match?(mod)
        return false unless app_defined?(mod) || @configuration.include_gems

        true
      end

      def matches_pattern?(name, pattern)
        if pattern.end_with?("*")
          name.start_with?(pattern.delete_suffix("*"))
        else
          name == pattern
        end
      end

      def namespace_match?(mod)
        return true if @configuration.namespaces.empty?

        @configuration.namespaces.any? do |ns|
          mod.name.start_with?("#{ns}::") || mod.name == ns
        end
      end

      def app_defined?(mod)
        file = source_file(mod)
        return false unless file

        app_source_dirs.any? { |dir| file.start_with?(dir) }
      end

      def app_source_dirs
        @app_source_dirs ||= begin
          dirs = collect_source_dirs
          root = defined?(::Rails.root) && ::Rails.root ? ::Rails.root.to_s : nil
          dirs = dirs.select { |d| d.start_with?(root) } if root && !@configuration.include_gems
          dirs.map { |d| d.chomp("/") + "/" }
        end
      end

      def collect_source_dirs
        if defined?(::Rails.autoloaders) && ::Rails.autoloaders.respond_to?(:main)
          loader = ::Rails.autoloaders.main
          return loader.dirs.map(&:to_s) if loader.respond_to?(:dirs)
        end

        if defined?(::Rails.application) && ::Rails.application
          return ::Rails.application.config.eager_load_paths.map(&:to_s)
        end

        []
      end

      def source_file(mod)
        source_file_from_const(mod) ||
          source_file_from_instance_methods(mod) ||
          source_file_from_singleton_methods(mod)
      rescue NameError
        nil
      end

      def source_file_from_const(mod)
        return nil unless Object.respond_to?(:const_source_location)

        loc = Object.const_source_location(mod.name)
        loc&.first
      end

      def source_file_from_instance_methods(mod)
        mod.instance_methods(false).each do |m|
          loc = mod.instance_method(m).source_location
          return loc.first if loc
        end
        nil
      end

      def source_file_from_singleton_methods(mod)
        mod.methods(false).each do |m|
          loc = mod.method(m).source_location
          return loc.first if loc
        end
        nil
      end

      def build_node(mod)
        parts = mod.name.split("::")
        sc = mod.is_a?(Class) && mod.superclass && mod.superclass != Object ? mod.superclass.name : nil
        Node.new(
          id: mod.name,
          type: mod.is_a?(Class) ? "class" : "module",
          namespace: parts[0..-2],
          file: relative_path(source_file(mod)),
          superclass_name: sc
        )
      end

      def relative_path(file)
        return nil unless file
        return file unless defined?(::Rails.root) && ::Rails.root

        file.delete_prefix("#{::Rails.root}/")
      end
    end
  end
end
