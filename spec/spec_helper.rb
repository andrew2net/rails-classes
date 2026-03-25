# frozen_string_literal: true

require "simplecov"
SimpleCov.start

require "tmpdir"
require "rails/classes"

RSpec.configure do |config|
  config.example_status_persistence_file_path = ".rspec_status"
  config.disable_monkey_patching!

  config.expect_with :rspec do |c|
    c.syntax = :expect
  end

  config.before do
    Rails::Classes.reset_configuration!
  end
end
