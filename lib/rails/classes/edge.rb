# frozen_string_literal: true

module Rails
  module Classes
    class Edge
      attr_reader :source, :target, :type

      def initialize(source:, target:, type:)
        @source = source
        @target = target
        @type = type
      end

      def to_h
        { source: @source, target: @target, type: @type }
      end
    end
  end
end
