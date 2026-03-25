# frozen_string_literal: true

module Rails
  module Classes
    class Railtie < ::Rails::Railtie
      rake_tasks do
        namespace :rails_classes do
          desc "Generate an interactive HTML class diagram"
          task generate: :environment do
            path = ::Rails::Classes.generate
            puts "Class diagram generated: #{path}"
          end
        end
      end
    end
  end
end
