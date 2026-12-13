# frozen_string_literal: true

require "mytracelight/threaded_periodic_worker"

module MyTraceLight
  module Yabeda
    # Periodically calls Yabeda.collect! to trigger gauge collection blocks
    # registered by plugins like yabeda-puma-plugin, yabeda-gc, and
    # yabeda-gvl_metrics.
    #
    # In a pull-based system (Prometheus), the scrape request triggers
    # collection. In a push-based system (MyTraceLight), we need this periodic
    # worker to drive the collect → gauge.set → adapter.perform_gauge_set!
    # pipeline.
    class Collector < MyTraceLight::ThreadedPeriodicWorker
      DEFAULT_INTERVAL = 15 # seconds

      def initialize(configuration, interval: DEFAULT_INTERVAL)
        super(configuration.sdk_logger, interval)
        ensure_thread
      end

      def run
        ::Yabeda.collect!
      rescue => e
        log_warn("[MyTraceLight::Yabeda::Collector] collection failed: #{e.message}")
      end
    end
  end
end
