# frozen_string_literal: true

require 'benchmark/memory'
require "mytracelight-ruby"
require "mytracelight/benchmarks/benchmark_transport"
require_relative "application"

TestApp.configure do |config|
  config.middleware.delete ActionDispatch::DebugExceptions
  config.middleware.delete ActionDispatch::ShowExceptions
end

app = create_app do |config|
  config.sdk_logger = ::Logger.new(STDOUT)
  config.transport.transport_class = MyTraceLight::BenchmarkTransport
  config.breadcrumbs_logger = [:active_support_logger]
end

app.get("/exception")

Benchmark.memory do |x|
  x.report("master") { app.get("/exception") }
  x.report("branch") { app.get("/exception") }

  x.compare!
  x.hold!("/tmp/allocation_comparison.json")
end

# transport = MyTraceLight.get_current_client.transport
# puts(transport.events.count)
# puts(transport.events.first)
