# frozen_string_literal: true

require "mytracelight/resque/active_job_support/reporter"

module MyTraceLight
  module Resque
    # Sets up how ActiveJob jobs on Resque are reported in Rails apps.
    #
    # @see ActiveJobSupport
    class Railtie < ::Rails::Railtie
      initializer "mytracelight.resque.skippable_job_adapter", before: :load_environment_config do
        next unless defined?(::MyTraceLight::Rails)

        MyTraceLight::Configuration.after(:initialize) { rails.skippable_job_adapters << ActiveJobSupport::ACTIVE_JOB_ADAPTER }
        # The callback only covers configurations created from here on, so an app that
        # initialized MyTraceLight earlier gets the adapter added to its current configuration.
        MyTraceLight.configuration.rails.skippable_job_adapters << ActiveJobSupport::ACTIVE_JOB_ADAPTER if MyTraceLight.initialized?
      end

      config.after_initialize do
        next unless defined?(::MyTraceLight::Rails) && MyTraceLight::Rails.active_job_owns_adapter?(ActiveJobSupport::ACTIVE_JOB_ADAPTER)

        require "mytracelight/resque/active_job_extension"
        MyTraceLightReporter.singleton_class.prepend(ActiveJobSupport::Reporter)
      end
    end
  end
end
