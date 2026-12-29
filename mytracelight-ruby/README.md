<p align="center">
  <a href="https://mytracelight.my.id/?utm_source=github&utm_medium=logo" target="_blank">
    <b>MyTraceLight</b>
  </a>
</p>

MyTraceLight SDK for Ruby
===========

## Requirements

We test from Ruby 2.4 to Ruby 4.0 at the latest patchlevel/teeny version. We also support JRuby 9.0.

## Getting Started

### Install

> The gems are not on RubyGems yet. Take them from GitHub:
>
> ```ruby
> git "https://github.com/Endless-Creative-Corp/mytracelight-ruby.git", tag: "v1.0.0", glob: "*/*.gemspec" do
>   gem "mytracelight-ruby"
> end
> ```

```ruby
gem "mytracelight-ruby"
```

and depends on the integrations you want to have, you might also want to install these:

```ruby
gem "mytracelight-rails"
gem "mytracelight-sidekiq"
gem "mytracelight-delayed_job"
gem "mytracelight-resque"
gem "mytracelight-opentelemetry"
gem "mytracelight-yabeda"
```

### Configuration

You need to use MyTraceLight.init to initialize and configure your SDK:
```ruby
require "mytracelight-ruby"

MyTraceLight.init do |config|
  config.dsn = "MY_DSN"
end
```

To learn more about available configuration options, please visit the [official documentation](https://app.mytracelight.my.id/docs).

### Performance Monitoring

You can activate [performance monitoring](https://app.mytracelight.my.id/docs) by enabling traces sampling:

```ruby
MyTraceLight.init do |config|
  # set a uniform sample rate between 0.0 and 1.0
  config.traces_sample_rate = 0.2
  # you can also use traces_sampler for more fine-grained sampling
  # please click the link below to learn more
end
```

To learn more about sampling transactions, please visit the [official documentation](https://app.mytracelight.my.id/docs).

### Integrations

- Rack: included in `mytracelight-ruby`
- Rails: `mytracelight-rails`
- Sidekiq: `mytracelight-sidekiq`
- DelayedJob: `mytracelight-delayed_job`
- Resque: `mytracelight-resque`
- OpenTelemetry: `mytracelight-opentelemetry`
- Yabeda: `mytracelight-yabeda`

### Distributed tracing

Outgoing requests carry the `mytracelight-trace` and `baggage` headers. A trace continues across services when both sides use a MyTraceLight SDK.

## Resources

- [Documentation](https://app.mytracelight.my.id/docs)
- [Bug Tracker](https://github.com/Endless-Creative-Corp/mytracelight-ruby/issues)

## Contributing to the SDK

Please make sure to read the [CONTRIBUTING.md](https://github.com/Endless-Creative-Corp/mytracelight-ruby/blob/main/CONTRIBUTING.md) before making a pull request.

> [!WARNING]
> Example and sample code in mytracelight-rails/examples and mytracelight-rails/spec/dummy is unmaintained. Sample code may contain security vulnerabilities, should never be used in production, and exists only for illustrative purposes.

Licensed under the MIT License. See LICENSE.txt for copyright notices.
