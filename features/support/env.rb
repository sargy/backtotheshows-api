require 'simplecov'
SimpleCov.start 'rails' do
  add_filter '/spec/'
  add_filter '/features/'
  minimum_coverage 90
  command_name 'Cucumber'
  coverage_dir 'coverage/cucumber'
end
ENV['RAILS_ENV'] = 'test'

require File.expand_path('../../config/environment', __dir__)
require 'cucumber/rails'
require 'factory_bot_rails'
require 'database_cleaner/active_record'

ActionController::Base.allow_rescue = false

DatabaseCleaner.strategy = :truncation, { reset_ids: true }

Before do
  DatabaseCleaner.start
end

After do
  DatabaseCleaner.clean
end

# This is the key line — includes create, build, build_stubbed etc into the Cucumber world
World(FactoryBot::Syntax::Methods)