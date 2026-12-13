# frozen_string_literal: true

require 'benchmark/memory'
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

Benchmark.memory do |x|
  x.report("master") { MyTraceLight.capture_exception(exception) }
  x.report("branch") { MyTraceLight.capture_exception(exception) }

  x.compare!
  x.hold!("/tmp/allocation_comparison.json")
end
