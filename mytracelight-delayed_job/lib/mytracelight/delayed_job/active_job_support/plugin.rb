# frozen_string_literal: true

module MyTraceLight
  module DelayedJob
    # Support for ActiveJob jobs run through delayed_job, which reports them in
    # one of two modes:
    #
    # - By default, mytracelight-rails skips the delayed_job adapter and
    #   mytracelight-delayed_job reports ActiveJob jobs like other delayed_job jobs.
    # - When the app removes the delayed_job adapter from
    #   `config.rails.skippable_job_adapters`, mytracelight-rails reports them through
    #   {MyTraceLight::DelayedJob::ActiveJobExtension}, and {ActiveJobSupport::Plugin}
    #   keeps mytracelight-delayed_job from reporting them a second time.
    module ActiveJobSupport
      ACTIVE_JOB_ADAPTER = "ActiveJob::QueueAdapters::DelayedJobAdapter"
      ACTIVE_JOB_WRAPPER = "ActiveJob::QueueAdapters::DelayedJobAdapter::JobWrapper"
      RECORD_ID_KEY = "delayed_job_id"

      # Returns the `Active-Job` context mytracelight-delayed_job reports for the job's
      # serialized data.
      #
      # @param job_data [Hash, nil]
      # @return [Hash]
      def self.active_job_context(job_data)
        context = (job_data || {}).reject { |key, _value| key == MyTraceLight::Rails::ActiveJobExtensions::MYTRACELIGHT_PAYLOAD_KEY }
        context = context.reject { |key, _value| key == "arguments" } unless MyTraceLight.configuration.data_collection.queues
        context.transform_keys(&:to_sym)
      end

      # Returns whether the delayed_job record wraps an ActiveJob job.
      #
      # @param job [Delayed::Job]
      # @return [Boolean]
      def self.handles?(job)
        job.payload_object.class.name == ACTIVE_JOB_WRAPPER
      rescue ::Delayed::DeserializationError
        false
      end

      # Prepended to {MyTraceLight::DelayedJob::Plugin} when mytracelight-rails reports
      # ActiveJob jobs on delayed_job. For those jobs it passes the record id on to
      # mytracelight-rails and only captures errors mytracelight-rails didn't, such as ones
      # raised before the job runs.
      module Plugin
        def record(job, *args, &block)
          return super unless MyTraceLight.initialized? && ActiveJobSupport.handles?(job)

          hand_over_record_id(job)
          capture_unreported_exception(job) { block.call(job, *args) }
        end

        private

        def hand_over_record_id(job)
          job_data = job.payload_object.job_data
          mytracelight_data = (job_data[MyTraceLight::Rails::ActiveJobExtensions::MYTRACELIGHT_PAYLOAD_KEY] ||= {})
          mytracelight_data[RECORD_ID_KEY] = job.id.to_s
        end

        def capture_unreported_exception(job)
          yield
        rescue Exception => exception # rubocop:disable Lint/RescueException
          unless MyTraceLight.exception_captured?(exception)
            MyTraceLight.with_scope do |scope|
              contexts = generate_contexts(job)
              contexts[DelayedJob::Plugin::ACTIVE_JOB_CONTEXT_KEY]&.delete(MyTraceLight::Rails::ActiveJobExtensions::MYTRACELIGHT_PAYLOAD_KEY.to_sym)
              apply_job_scope(scope, job, contexts)
              capture_exception(exception, job)
            end
          end
          raise
        end
      end
    end
  end
end
