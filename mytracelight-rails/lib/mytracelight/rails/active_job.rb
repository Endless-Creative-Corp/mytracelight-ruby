# frozen_string_literal: true

require "set"
require "mytracelight/rails/serializer"
require "mytracelight/rails/error_reporter_context"
require "mytracelight/rails/active_job_extension"

module MyTraceLight
  module Rails
    module ActiveJobExtensions
      MYTRACELIGHT_PAYLOAD_KEY = "_mytracelight"

      USER_FIELDS_ALLOWLIST = %w[id email username].freeze

      def self.prepended(base)
        base.attr_accessor :_mytracelight
        base.attr_reader :_mytracelight_job_data
      end

      def perform_now
        if !MyTraceLight.initialized? || already_supported_by_mytracelight_integration?
          super
        else
          MyTraceLightReporter.record(self) { super }
        end
      end

      def serialize
        payload = super
        return payload if !MyTraceLight.initialized? || already_supported_by_mytracelight_integration?
        MyTraceLightReporter.prepare_payload(self, payload)
      end

      def deserialize(job_data)
        super
        return if !MyTraceLight.initialized? || already_supported_by_mytracelight_integration?

        begin
          @_mytracelight_job_data = job_data
          self._mytracelight = job_data[MYTRACELIGHT_PAYLOAD_KEY]
        rescue StandardError => e
          MyTraceLight.sdk_logger&.error("mytracelight-rails: failed to extract _mytracelight payload: #{e.class}: #{e.message}\n  #{Array(e.backtrace).first(5).join("\n  ")}")
        end
      end

      def already_supported_by_mytracelight_integration?
        !MyTraceLight::Rails.active_job_owns_adapter?(self.class.queue_adapter.class)
      end

      class MyTraceLightReporter
        OP_NAME = MyTraceLight::JobExtensions::Extension::PROCESS_OP
        SPAN_ORIGIN = ActiveJobExtension::SPAN_ORIGIN
        MESSAGING_SYSTEM_FALLBACK = "activejob"

        EVENT_HANDLERS = {
          "enqueue_retry.active_job" => :retry_handler
        }

        class << self
          def prepare_payload(job, payload)
            MyTraceLight::Rails.active_job_extension_for(job.class).prepare_payload(job: job, payload: payload)
          end

          def producer_callback_registered?
            @producer_callback_registered ||= false
          end

          def producer_callback_registered!
            @producer_callback_registered = true
          end

          def record_producer_span(job, &enqueue)
            return yield if !MyTraceLight.initialized? || job.already_supported_by_mytracelight_integration?

            MyTraceLight::Rails.active_job_extension_for(job.class).instrument_enqueue(job: job, &enqueue)
          end

          def record(job, &block)
            with_isolated_scope do |scope|
              record_in_scope(scope, job, &block)
            end
          end

          def record_in_scope(scope, job)
            extension = MyTraceLight::Rails.active_job_extension_for(job.class)
            transaction = nil

            begin
              transaction = extension.start_job(scope: scope, job: job)

              yield.tap do
                extension.finish_job(transaction: transaction, status: 200)
              end
            rescue Exception => e # rubocop:disable Lint/RescueException
              extension.finish_job(transaction: transaction, status: 500)

              if extension.safely("decide whether to report the job exception", fallback: true) { extension.report_exception?(job: job, exception: e) }
                extension.capture_exception(job: job, exception: e)
              end

              raise
            end
          end

          def capture_exception(job, e)
            MyTraceLight::Rails.active_job_extension_for(job.class).capture_exception(job: job, exception: e)
          end

          def register_event_handlers
            EVENT_HANDLERS.each do |name, handler|
              subscribers << ActiveSupport::Notifications.subscribe(name) do |*args|
                public_send(handler, *args)
              end
            end
          end

          def detach_event_handlers
            subscribers.each do |subscriber|
              ActiveSupport::Notifications.unsubscribe(subscriber)
            end
            subscribers.clear
          end

          # This handler does not capture error unless `active_job_report_on_retry_error` is true
          def retry_handler(*args)
            handle_error_event(*args) do |job, error|
              return if error.nil?
              return if !MyTraceLight.initialized? || job.already_supported_by_mytracelight_integration?

              extension = MyTraceLight::Rails.active_job_extension_for(job.class)
              report = extension.safely("decide whether to report the retried exception", fallback: MyTraceLight.configuration.rails.active_job_report_on_retry_error) do
                extension.report_retried_exception?(job: job, exception: error)
              end
              return unless report

              extension.capture_exception(job: job, exception: error)
            end
          end

          def handle_error_event(*args)
            event = ActiveSupport::Notifications::Event.new(*args)
            yield(event.payload[:job], event.payload[:error])
          end

          private :record_in_scope

          private

          def with_isolated_scope(&block)
            original_hub = MyTraceLight.get_current_hub_internal
            MyTraceLight.clone_hub_to_current_thread
            MyTraceLight.with_scope(&block)
          ensure
            MyTraceLight.set_current_hub_internal(original_hub)
          end

          def subscribers
            @__subscribers__ ||= Set.new
          end
        end
      end
    end
  end
end
