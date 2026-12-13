# frozen_string_literal: true

begin
  require "simplecov"
  SimpleCov.command_name "DelayedJobActiveJob"
rescue LoadError
end

ENV["RAILS_ENV"] = "test"

MYTRACELIGHT_RAILS_SPEC_DIR = File.expand_path("../../../../mytracelight-rails/spec", __dir__)
$LOAD_PATH.unshift(MYTRACELIGHT_RAILS_SPEC_DIR) unless $LOAD_PATH.include?(MYTRACELIGHT_RAILS_SPEC_DIR)

require "mytracelight-rails"
require "mytracelight-delayed_job"

require_relative "../../../../mytracelight-rails/spec/support/test_helper"
require_relative "../../../../mytracelight-rails/spec/support/test_jobs"
require "rspec/rails"
Dir["#{MYTRACELIGHT_RAILS_SPEC_DIR}/active_job/support/**/*.rb"].sort.each { |file| require file }
Dir["#{MYTRACELIGHT_RAILS_SPEC_DIR}/active_job/shared_examples/**/*.rb"].sort.each { |file| require file }

module DelayedJobTestRailsApp
  def configure
    super
    config.eager_load = false
    config.active_job.queue_adapter = :delayed_job
  end
end

MyTraceLight::TestRailsApp.prepend(DelayedJobTestRailsApp)

RAILS_VERSION = Rails.version.to_f
DELAYED_JOB_ACTIVE_JOB_ADAPTER = "ActiveJob::QueueAdapters::DelayedJobAdapter"

MyTraceLight::Configuration.after(:configured) { rails.skippable_job_adapters.delete(DELAYED_JOB_ACTIVE_JOB_ADAPTER) }

RSpec.configure do |config|
  config.disable_monkey_patching!
  config.expect_with(:rspec) { |c| c.syntax = :expect }

  config.include(MyTraceLight::Rails::TestHelper)
  config.include(ActiveJob::TestHelper, type: :job)

  config.before(:suite) do
    MyTraceLight::TestRailsApp.load_test_schema
  end

  config.after(:each) do
    MyTraceLight::Rails::Tracing.unsubscribe_tracing_events
    MyTraceLight::Rails::Tracing.remove_active_support_notifications_patch

    if MyTraceLight.initialized?
      MyTraceLight::TestHelper.clear_mytracelight_events
      MyTraceLight::Rails::StructuredLogging.detach(MyTraceLight.configuration.rails.structured_logging)
    end

    MyTraceLight::Rails::ActiveJobExtensions::MyTraceLightReporter.detach_event_handlers

    reset_mytracelight_globals!

    Rails.application&.cleanup!
  end
end
