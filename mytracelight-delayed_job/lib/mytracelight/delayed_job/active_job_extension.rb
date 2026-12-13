# frozen_string_literal: true

require "mytracelight/rails/active_job_extension"
require "mytracelight/delayed_job/active_job_support/plugin"

module MyTraceLight
  module DelayedJob
    # The extension mytracelight-rails uses for ActiveJob jobs on delayed_job when the
    # app lets mytracelight-rails report them. It keeps mytracelight-delayed_job's context,
    # tags, origin and integration, so these jobs look the same in MyTraceLight in
    # either mode.
    #
    # @see ActiveJobSupport
    class ActiveJobExtension < MyTraceLight::Rails::ActiveJobExtension
      def initialize(name: :delayed_job, integration: MyTraceLight::DelayedJob, origin: Plugin::SPAN_ORIGIN, **dependencies)
        super(name: name, integration: integration, origin: origin, **dependencies)
      end

      # Adds mytracelight-delayed_job's `Active-Job` context and `delayed_job.*` tags.
      #
      # @see MyTraceLight::JobExtensions::Extension#scope_data
      def scope_data(job:, **)
        tags = { "delayed_job.queue" => job.queue_name }
        record_id = job._mytracelight&.[](ActiveJobSupport::RECORD_ID_KEY)
        tags["delayed_job.id"] = record_id if record_id

        { contexts: { Plugin::ACTIVE_JOB_CONTEXT_KEY => ActiveJobSupport.active_job_context(job._mytracelight_job_data) }, tags: tags }
      end
    end

    MyTraceLight::Rails.register_active_job_extension(:delayed_job, ActiveJobExtension.new)
  end
end
