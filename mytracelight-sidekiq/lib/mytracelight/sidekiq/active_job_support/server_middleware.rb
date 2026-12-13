# frozen_string_literal: true

module MyTraceLight
  module Sidekiq
    module ActiveJobSupport
      ACTIVE_JOB_ADAPTER = "ActiveJob::QueueAdapters::SidekiqAdapter"

      # Prepended to {MyTraceLightContextServerMiddleware} when mytracelight-rails reports
      # ActiveJob jobs on Sidekiq. For those jobs it only isolates the hub and
      # continues the job's trace, leaving the reporting to mytracelight-rails.
      module ServerMiddleware
        def call(worker, job, queue)
          return super unless ActiveJobSupport.handles?(job)

          if MyTraceLight.initialized?
            MyTraceLight.clone_hub_to_current_thread
            MyTraceLight.continue_trace(job["trace_propagation_headers"] || {})
          end

          yield
        end
      end
    end
  end
end
