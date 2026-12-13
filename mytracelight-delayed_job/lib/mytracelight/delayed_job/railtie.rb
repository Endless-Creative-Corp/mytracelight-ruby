# frozen_string_literal: true

require "mytracelight/delayed_job/active_job_support/plugin"

module MyTraceLight
  module DelayedJob
    # Sets up how ActiveJob jobs on delayed_job are reported in Rails apps.
    #
    # @see ActiveJobSupport
    class Railtie < ::Rails::Railtie
      initializer "mytracelight.delayed_job.skippable_job_adapter", before: :load_environment_config do
        next unless defined?(::MyTraceLight::Rails)

        MyTraceLight::Configuration.after(:initialize) { rails.skippable_job_adapters << ActiveJobSupport::ACTIVE_JOB_ADAPTER }
        # The callback only covers configurations created from here on, so an app that
        # initialized MyTraceLight earlier gets the adapter added to its current configuration.
        MyTraceLight.configuration.rails.skippable_job_adapters << ActiveJobSupport::ACTIVE_JOB_ADAPTER if MyTraceLight.initialized?
      end

      config.after_initialize do
        next unless defined?(::MyTraceLight::Rails) && MyTraceLight::Rails.active_job_owns_adapter?(ActiveJobSupport::ACTIVE_JOB_ADAPTER)

        require "mytracelight/delayed_job/active_job_extension"
        Plugin.singleton_class.prepend(ActiveJobSupport::Plugin)
      end
    end
  end
end
