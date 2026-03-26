# frozen_string_literal: true

module Rails
  module Classes
    class Node
      attr_reader :id, :type, :namespace, :file, :superclass_name

      def initialize(id:, type:, namespace: [], file: nil, superclass_name: nil)
        @id = id
        @type = type
        @namespace = namespace
        @file = file
        @superclass_name = superclass_name
      end

      def to_h
        h = { id: @id, type: @type }
        h[:namespace] = @namespace unless @namespace.empty?
        h[:file] = @file if @file
        h[:superclass] = @superclass_name if @superclass_name
        h
      end
    end
  end
end
