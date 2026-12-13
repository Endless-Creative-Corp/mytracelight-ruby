# frozen_string_literal: true

require "mytracelight/sidekiq/job_extension"

module MyTraceLight
  module Sidekiq
    # Support for ActiveJob jobs run through Sidekiq, which reports them in one of
    # two modes:
    #
    # - By default, mytracelight-rails skips the Sidekiq adapter and mytracelight-sidekiq
    #   reports ActiveJob jobs like other Sidekiq jobs, through
    #   {ActiveJobSupport::JobExtension}.
    # - When the app removes the Sidekiq adapter from
    #   `config.rails.skippable_job_adapters`, mytracelight-rails reports them through
    #   {MyTraceLight::Sidekiq::ActiveJobExtension}, and {ActiveJobSupport::ServerMiddleware}
    #   keeps mytracelight-sidekiq from reporting them a second time.
    module ActiveJobSupport
      RESERVED_KEY_PREFIX = /^_aj_/

      # Returns whether the Sidekiq job wraps an ActiveJob job.
      #
      # @param job [Hash]
      # @return [Boolean]
      def self.handles?(job)
        job.is_a?(Hash) && job.key?("wrapped")
      end

      # The extension mytracelight-sidekiq uses for ActiveJob jobs it reports itself. It
      # names jobs after the ActiveJob class and keeps ActiveJob's serialization
      # details out of error events.
      class JobExtension < MyTraceLight::Sidekiq::JobExtension
        # Names the transaction `Sidekiq/<ActiveJob class>`.
        #
        # @see MyTraceLight::JobExtensions::Extension#transaction_name
        def transaction_name(job:, **)
          "#{SIDEKIQ_NAME}/#{job["wrapped"]}"
        end

        # Also replaces ActiveJob's serialized values with readable ones.
        #
        # @see MyTraceLight::Sidekiq::JobExtension#error_context
        def error_context(context)
          strip_reserved_keys(super)
        end

        private

        def without_arguments(context)
          return context if MyTraceLight.configuration.data_collection.queues

          super.merge(context.slice("args").transform_values { |args| without_active_job_arguments(args) })
        end

        def without_active_job_arguments(args)
          Array(args).grep(Hash).map { |payload| payload.reject { |key, _value| key.to_s == "arguments" } }
        end

        def strip_reserved_keys(value)
          case value
          when Array
            value.map { |item| strip_reserved_keys(item) }
          when Hash
            value.to_h { |key, item| [reserved_key?(key) ? key.to_s.sub(RESERVED_KEY_PREFIX, "") : key, strip_reserved_keys(item)] }
          else
            defined?(::GlobalID) && value.is_a?(::GlobalID) ? value.to_s : value
          end
        end

        def reserved_key?(key)
          key.to_s.match?(RESERVED_KEY_PREFIX)
        end
      end
    end
  end
end
