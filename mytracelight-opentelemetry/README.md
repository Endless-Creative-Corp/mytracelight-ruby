<p align="center">
  <a href="https://mytracelight.my.id" target="_blank" align="center">
    <b>MyTraceLight</b>
  </a>
  <br>
</p>

# mytracelight-opentelemetry, the OpenTelemetry integration for MyTraceLight's Ruby client

---

[![Gem Version](https://img.shields.io/gem/v/mytracelight-opentelemetry.svg)](https://rubygems.org/gems/mytracelight-opentelemetry)
[![Gem](https://img.shields.io/gem/dt/mytracelight-opentelemetry.svg)](https://rubygems.org/gems/mytracelight-opentelemetry/)

[Documentation](https://app.mytracelight.my.id/docs) | [Bug Tracker](https://github.com/Endless-Creative-Corp/mytracelight-ruby/issues)

The official Ruby-language client and integration layer for the [MyTraceLight](https://mytracelight.my.id) error reporting API.

## Getting Started

### Install

> The gems are not on RubyGems yet. Take them from GitHub:
>
> ```ruby
> git "https://github.com/Endless-Creative-Corp/mytracelight-ruby.git", tag: "v1.0.0", glob: "*/*.gemspec" do
>   gem "mytracelight-opentelemetry"
> end
> ```

```ruby
gem "mytracelight-ruby"
gem "mytracelight-rails"
gem "mytracelight-opentelemetry"

gem "opentelemetry-sdk"
gem "opentelemetry-instrumentation-all"
```

### Configuration

Initialize MyTraceLight for tracing and set the `instrumenter` to `:otel`.
```ruby
# config/initializers/mytracelight.rb

MyTraceLight.init do |config|
  config.dsn = "MY_DSN"
  config.traces_sample_rate = 1.0
  config.instrumenter = :otel
end
```

This will disable all MyTraceLight instrumentation and rely on the chosen OpenTelemetry tracers for creating spans.

Next, configure OpenTelemetry as per your needs and hook in the MyTraceLight span processor and propagator.

```ruby
# config/initializers/otel.rb

OpenTelemetry::SDK.configure do |c|
  c.use_all
  c.add_span_processor(MyTraceLight::OpenTelemetry::SpanProcessor.instance)
end

OpenTelemetry.propagation = MyTraceLight::OpenTelemetry::Propagator.new
```

Licensed under the MIT License. See LICENSE.txt for copyright notices.
