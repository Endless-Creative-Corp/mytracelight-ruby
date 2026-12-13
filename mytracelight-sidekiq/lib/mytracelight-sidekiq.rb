# frozen_string_literal: true

require "sidekiq"
require "mytracelight-ruby"
require "mytracelight/integrable"
require "mytracelight/sidekiq/version"
require "mytracelight/sidekiq/configuration"
require "mytracelight/sidekiq/job_extension"
require "mytracelight/sidekiq/active_job_support/job_extension"
require "mytracelight/sidekiq/error_handler"
require "mytracelight/sidekiq/mytracelight_context_middleware"

module MyTraceLight
  module Sidekiq
    extend MyTraceLight::Integrable

    register_integration name: "sidekiq", version: MyTraceLight::Sidekiq::VERSION

    # Returns the extension for plain Sidekiq jobs.
    #
    # @return [JobExtension]
    def self.job_extension
      @job_extension ||= JobExtension.new
    end

    # Returns the extension for ActiveJob jobs that mytracelight-sidekiq reports itself.
    #
    # @return [ActiveJobSupport::JobExtension]
    # @see ActiveJobSupport
    def self.active_job_extension
      @active_job_extension ||= ActiveJobSupport::JobExtension.new
    end

    # Returns the extension for the given Sidekiq job: {active_job_extension} for
    # ActiveJob jobs, `default` otherwise.
    #
    # @param job [Hash] the Sidekiq job
    # @param default [JobExtension]
    # @return [JobExtension]
    def self.job_extension_for(job, default: job_extension)
      ActiveJobSupport.handles?(job) ? active_job_extension : default
    end
  end
end

require "mytracelight/sidekiq/railtie" if defined?(::Rails::Railtie)

Sidekiq.configure_server do |config|
  config.error_handlers << MyTraceLight::Sidekiq::ErrorHandler.new
  config.server_middleware do |chain|
    chain.add MyTraceLight::Sidekiq::MyTraceLightContextServerMiddleware
  end
  config.client_middleware do |chain|
    chain.add MyTraceLight::Sidekiq::MyTraceLightContextClientMiddleware
  end
end

Sidekiq.configure_client do |config|
  config.client_middleware do |chain|
    chain.add MyTraceLight::Sidekiq::MyTraceLightContextClientMiddleware
  end
end

# patches
require "mytracelight/sidekiq/cron/helpers"
require "mytracelight/sidekiq/cron/job"
require "mytracelight/sidekiq-scheduler/scheduler"
