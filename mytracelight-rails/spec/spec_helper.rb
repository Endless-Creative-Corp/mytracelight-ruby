# frozen_string_literal: true

require "bundler/setup"

ENV["RAILS_ENV"] = "test"

begin
  require "debug/prelude"
rescue LoadError
end

require "mytracelight-ruby"
require "mytracelight-rails"
require_relative "../../spec/support/fork_helper"

require "simplecov"

SimpleCov.start do
  project_name "mytracelight-rails"
  root File.join(__FILE__, "../../../")
  coverage_dir File.join(__FILE__, "../../coverage")
end


if ENV["CI"]
  require 'simplecov-cobertura'
  SimpleCov.formatter = SimpleCov::Formatter::CoberturaFormatter
end

Dir["#{__dir__}/support/**/*.rb"].each { |file| require file }
Dir["#{__dir__}/active_job/support/**/*.rb"].each { |file| require file }
Dir["#{__dir__}/active_job/shared_examples/**/*.rb"].each { |file| require file }

RAILS_VERSION = Rails.version.to_f

puts "\n"
puts "*"*80
puts "Running tests for Rails #{RAILS_VERSION}"
puts "*"*80
puts "\n"

# Need to be required after rails is loaded from the dummy app
require "rspec/retry"
require "rspec/rails"

RSpec.configure do |config|
  # Enable flags like --only-failures and --next-failure
  config.example_status_persistence_file_path = ".rspec_status"

  # Disable RSpec exposing methods globally on `Module` and `main`
  config.disable_monkey_patching!

  config.include(Test::ForkHelper)

  config.expect_with :rspec do |c|
    c.syntax = :expect
  end

  config.include(MyTraceLight::Rails::TestHelper)

  config.before :suite do
    MyTraceLight::TestRailsApp.load_test_schema
  end

  config.before :each do
    # Make sure we reset the env in case something leaks in
    ENV.delete('MYTRACELIGHT_DSN')
    ENV.delete('MYTRACELIGHT_CURRENT_ENV')
    ENV.delete('MYTRACELIGHT_ENVIRONMENT')
    ENV.delete('MYTRACELIGHT_RELEASE')
    ENV.delete('RAILS_ENV')
    ENV.delete('RACK_ENV')
  end

  config.after :each do
    MyTraceLight::Rails::Tracing.unsubscribe_tracing_events
    expect(MyTraceLight::Rails::Tracing.subscribed_tracing_events).to be_empty
    MyTraceLight::Rails::Tracing.remove_active_support_notifications_patch

    if MyTraceLight.initialized?
      MyTraceLight::TestHelper.clear_mytracelight_events
      MyTraceLight::Rails::StructuredLogging.detach(MyTraceLight.configuration.rails.structured_logging)
    end

    if defined?(MyTraceLight::Rails::ActiveJobExtensions)
      MyTraceLight::Rails::ActiveJobExtensions::MyTraceLightReporter.detach_event_handlers
    end

    reset_mytracelight_globals!

    MyTraceLight::Rails.active_job_extensions.clear

    Rails.application&.cleanup!
  end

  config.include ActiveJob::TestHelper, type: :job
end

def reload_send_event_job
  MyTraceLight.send(:remove_const, "SendEventJob") if defined?(MyTraceLight::SendEventJob)
  expect(defined?(MyTraceLight::SendEventJob)).to eq(nil)
  load File.join(Dir.pwd, "app", "jobs", "mytracelight", "send_event_job.rb")
end
