# frozen_string_literal: true

module Rails
  module Classes
    class Configuration
      attr_accessor :output_path, :include_gems, :namespaces, :exclude, :title, :theme,
                    :namespace_group_level

      def initialize
        @output_path = "docs/classes.html"
        @include_gems = false
        @namespaces = []
        @exclude = []
        @title = "Class Diagram"
        @theme = :auto
        @namespace_group_level = 1
      end
    end
  end
end
