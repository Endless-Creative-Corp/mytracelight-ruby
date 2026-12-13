# frozen_string_literal: true

require "mytracelight/rails/active_job_extension"

module MyTraceLight
  module Sidekiq
    # The extension mytracelight-rails uses for ActiveJob jobs on Sidekiq when the app
    # lets mytracelight-rails report them. It keeps Sidekiq's transaction names, origin
    # and integration, so these jobs look the same in MyTraceLight in either mode.
    #
    # @see ActiveJobSupport
    class ActiveJobExtension < MyTraceLight::Rails::ActiveJobExtension
      def initialize(name: :sidekiq_active_job, integration: MyTraceLight::Sidekiq, origin: JobExtension::SPAN_ORIGIN, **dependencies)
        super(name: name, integration: integration, origin: origin, **dependencies)
      end

      # Leaves the `queue.publish` span to {MyTraceLightContextClientMiddleware}.
      #
      # @see MyTraceLight::JobExtensions::Extension#record_publish_span?
      def record_publish_span?(job:, **)
        false
      end

      # Identifies the message by its Sidekiq jid, as the `queue.publish` span
      # recorded by {MyTraceLightContextClientMiddleware} does.
      #
      # @see MyTraceLight::JobExtensions::Extension#messaging_data
      def messaging_data(job:, **context)
        data = super
        data[:message_id] = job.provider_job_id if job.provider_job_id
        data
      end

      # Names the transaction `Sidekiq/<ActiveJob class>`.
      #
      # @see MyTraceLight::JobExtensions::Extension#transaction_name
      def transaction_name(job:, **)
        "#{JobExtension::SIDEKIQ_NAME}/#{super}"
      end
    end

    MyTraceLight::Rails.register_active_job_extension(:sidekiq, ActiveJobExtension.new)
  end
end
