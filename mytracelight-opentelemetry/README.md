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
[![SemVer](https://api.dependabot.com/badges/compatibility_score?dependency-name=mytracelight-opentelemetry&package-manager=bundler&version-scheme=semver)](https://dependabot.com/compatibility-score.html?dependency-name=mytracelight-opentelemetry&package-manager=bundler&version-scheme=semver)


[Documentation](https://docs.mytracelight.my.id/platforms/ruby/guides/opentelemetry/) | [Bug Tracker](https://github.com/Endless-Creative-Corp/mytracelight-ruby/issues) | [Forum](https://forum.mytracelight.my.id/) | IRC: irc.freenode.net, #mytracelight

The official Ruby-language client and integration layer for the [MyTraceLight](https://github.com/getsentry/sentry) error reporting API.


## Getting Started

### Install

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

