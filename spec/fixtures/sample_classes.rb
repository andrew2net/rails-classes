# frozen_string_literal: true

module SampleApp
  class Base
    def base_method; end
  end

  class User < Base
    def user_method; end
  end

  module Auditable
    def audit_method; end
  end

  module Searchable
    def search_method; end
  end

  class Post < Base
    include Auditable

    def post_method; end
  end

  class Comment < Base
    include Auditable
    extend Searchable

    def comment_method; end
  end

  module Admin
    class Dashboard < Base
      def dashboard_method; end
    end
  end
end
