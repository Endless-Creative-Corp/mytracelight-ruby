# frozen_string_literal: true

require 'benchmark/ipsa'
require "mytracelight-ruby"
require "mytracelight/benchmarks/benchmark_transport"

MyTraceLight.init do |config|
  config.sdk_logger = ::Logger.new(nil)
  config.dsn = "dummy://12345:67890@mytracelight.localdomain:3000/mytracelight/42"
  config.transport.transport_class = MyTraceLight::BenchmarkTransport
  config.breadcrumbs_logger = [:mytracelight_logger]
end

exception = begin
              1/0
            rescue => exp
              exp
            end

MyTraceLight.capture_exception(exception)

report = MemoryProfiler.report do
  MyTraceLight.capture_exception(exception)
end

report.pretty_print
