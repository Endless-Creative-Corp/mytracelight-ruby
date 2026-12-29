<p align="center">
  <a href="https://mytracelight.my.id/?utm_source=github&utm_medium=logo" target="_blank">
    <b>MyTraceLight</b>
  </a>
</p>


MyTraceLight SDK for Ruby
===========

## Requirements

We test from Ruby 2.4 to Ruby 4.0 at the latest patchlevel/teeny version. We also support JRuby 9.0.

If you use self-hosted MyTraceLight, please also make sure its version is above `20.6.0`.

## Getting Started

### Install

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

To learn more about available configuration options, please visit the [official documentation](https://docs.mytracelight.my.id/platforms/ruby/configuration/options/).

### Performance Monitoring

You can activate [performance monitoring](https://docs.mytracelight.my.id/platforms/ruby/performance) by enabling traces sampling:

```ruby
MyTraceLight.init do |config|
  # set a uniform sample rate between 0.0 and 1.0
  config.traces_sample_rate = 0.2
  # you can also use traces_sampler for more fine-grained sampling
  # please click the link below to learn more
end
```

To learn more about sampling transactions, please visit the [official documentation](https://docs.mytracelight.my.id/platforms/ruby/configuration/sampling/#configuring-the-transaction-sample-rate).

### [Migration Guide](https://docs.mytracelight.my.id/platforms/ruby/migration/)

### Integrations

- [Rack](https://docs.mytracelight.my.id/platforms/ruby/guides/rack/)
- [Rails](https://docs.mytracelight.my.id/platforms/ruby/guides/rails/)
- [Sidekiq](https://docs.mytracelight.my.id/platforms/ruby/guides/sidekiq/)
- [DelayedJob](https://docs.mytracelight.my.id/platforms/ruby/guides/delayed_job/)
- [Resque](https://docs.mytracelight.my.id/platforms/ruby/guides/resque/)
- [OpenTelemetry](https://docs.mytracelight.my.id/platforms/ruby/performance/instrumentation/opentelemetry/)
- [Yabeda](https://docs.mytracelight.my.id/platforms/ruby/guides/yabeda/)

### Enriching Events

- [Add more data to the current scope](https://docs.mytracelight.my.id/platforms/ruby/guides/rack/enriching-events/scopes/)
- [Add custom breadcrumbs](https://docs.mytracelight.my.id/platforms/ruby/guides/rack/enriching-events/breadcrumbs/)
- [Add contextual data](https://docs.mytracelight.my.id/platforms/ruby/guides/rack/enriching-events/context/)
- [Add tags](https://docs.mytracelight.my.id/platforms/ruby/guides/rack/enriching-events/tags/)

## Resources

* [![Ruby docs](https://img.shields.io/badge/documentation-mytracelight.io-green.svg?label=ruby%20docs)](https://docs.mytracelight.my.id/platforms/ruby/)
* [![Forum](https://img.shields.io/badge/forum-mytracelight-green.svg)](https://forum.mytracelight.my.id/c/sdks)
* [![Stack Overflow](https://img.shields.io/badge/stack%20overflow-mytracelight-green.svg)](https://stackoverflow.com/questions/tagged/mytracelight)

## Contributing to the SDK

Please make sure to read the [CONTRIBUTING.md](https://github.com/Endless-Creative-Corp/mytracelight-ruby/blob/main/CONTRIBUTING.md) before making a pull request.

Thanks to everyone who has contributed to this project so far.

<a href="https://github.com/Endless-Creative-Corp/mytracelight-ruby/graphs/contributors">
  <img src="https://contributors-img.web.app/image?repo=Endless-Creative-Corp/mytracelight-ruby" />
</a>

> [!WARNING]
> Example and sample code in mytracelight-rails/examples and mytracelight-rails/spec/dummy is unmaintained. Sample code may contain security vulnerabilities, should never be used in production, and exists only for illustrative purposes.
