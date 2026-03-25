# frozen_string_literal: true

module Rails
  module Classes
    class Node
      attr_reader :id, :type, :namespace, :file

      def initialize(id:, type:, namespace: [], file: nil)
        @id = id
        @type = type
        @namespace = namespace
        @file = file
      end

      def to_h
        h = { id: @id, type: @type }
        h[:namespace] = @namespace unless @namespace.empty?
        h[:file] = @file if @file
        h
      end
    end
  end
end
