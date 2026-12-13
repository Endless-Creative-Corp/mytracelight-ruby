# frozen_string_literal: true

require "bundler/setup"
begin
  require "debug/prelude"
rescue LoadError
end

require 'simplecov'

SimpleCov.start do
  project_name "mytracelight-opentelemetry"
  root File.join(__FILE__, "../../../")
  coverage_dir File.join(__FILE__, "../../coverage")
end

if ENV["CI"]
  require 'simplecov-cobertura'
  SimpleCov.formatter = SimpleCov::Formatter::CoberturaFormatter
end

require "mytracelight-ruby"
require "mytracelight/test_helper"
require "mytracelight-opentelemetry"
require "opentelemetry/sdk"

RSpec.configure do |config|
  # Enable flags like --only-failures and --next-failure
  config.example_status_persistence_file_path = ".rspec_status"

  # Disable RSpec exposing methods globally on `Module` and `main`
  config.disable_monkey_patching!

  config.expect_with :rspec do |c|
    c.syntax = :expect
  end

  config.include(MyTraceLight::TestHelper)

  config.after :each do
    reset_mytracelight_globals!
    MyTraceLight::Scope.global_event_processors.clear
  end
end

def perform_basic_setup
  MyTraceLight.init do |config|
    config.sdk_logger = Logger.new(nil)
    config.dsn = MyTraceLight::TestHelper::DUMMY_DSN
    config.transport.transport_class = MyTraceLight::DummyTransport
    config.background_worker_threads = 0
    config.instrumenter = :otel
    config.traces_sample_rate = 1.0
    yield(config) if block_given?
  end

  if MyTraceLight.configuration.instrumenter == :otel
    MyTraceLight::OpenTelemetry::SpanProcessor.instance.send(:setup_event_processor)
  end
end

def perform_otel_setup
  ::OpenTelemetry::SDK.configure do |c|
    # suppress otlp warnings
    c.logger = Logger.new(File::NULL)
  end
end
