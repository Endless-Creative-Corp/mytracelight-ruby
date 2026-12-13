# frozen_string_literal: true

require "bundler/setup"
begin
  require "debug/prelude"
rescue LoadError
end

require "mytracelight-ruby"
require "mytracelight/test_helper"

require 'simplecov'

SimpleCov.start do
  project_name "mytracelight-yabeda"
  root File.join(__FILE__, "../../../")
  coverage_dir File.join(__FILE__, "../../coverage")
end

if ENV["CI"]
  require 'simplecov-cobertura'
  SimpleCov.formatter = SimpleCov::Formatter::CoberturaFormatter
end

require "mytracelight-yabeda"

DUMMY_DSN = 'http://12345:67890@mytracelight.localdomain/mytracelight/42'

RSpec.configure do |config|
  config.example_status_persistence_file_path = ".rspec_status"
  config.disable_monkey_patching!

  config.expect_with :rspec do |c|
    c.syntax = :expect
  end

  config.before :each do
    ENV.delete('MYTRACELIGHT_DSN')
    ENV.delete('MYTRACELIGHT_CURRENT_ENV')
    ENV.delete('MYTRACELIGHT_ENVIRONMENT')
    ENV.delete('MYTRACELIGHT_RELEASE')
  end

  config.include(MyTraceLight::TestHelper)

  config.after :each do
    MyTraceLight::Yabeda.collector&.kill
    MyTraceLight::Yabeda.collector = nil
    reset_mytracelight_globals!
  end
end

def perform_basic_setup
  MyTraceLight.init do |config|
    config.dsn = DUMMY_DSN
    config.sdk_logger = ::Logger.new(nil)
    config.background_worker_threads = 0
    config.transport.transport_class = MyTraceLight::DummyTransport

    yield config if block_given?
  end
end
