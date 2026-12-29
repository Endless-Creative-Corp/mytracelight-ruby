<p align="center">
  <a href="https://mytracelight.my.id" target="_blank" align="center">
    <b>MyTraceLight</b>
  </a>
  <br>
</p>

# mytracelight-rails, the Rails integration for MyTraceLight's Ruby client

---


[![Gem Version](https://img.shields.io/gem/v/mytracelight-rails.svg)](https://rubygems.org/gems/mytracelight-rails)
[![Gem](https://img.shields.io/gem/dt/mytracelight-rails.svg)](https://rubygems.org/gems/mytracelight-rails/)
[![SemVer](https://api.dependabot.com/badges/compatibility_score?dependency-name=mytracelight-rails&package-manager=bundler&version-scheme=semver)](https://dependabot.com/compatibility-score.html?dependency-name=mytracelight-rails&package-manager=bundler&version-scheme=semver)


[Documentation](https://docs.mytracelight.my.id/platforms/ruby/guides/rails/) | [Bug Tracker](https://github.com/Endless-Creative-Corp/mytracelight-ruby/issues) | [Forum](https://forum.mytracelight.my.id/) | IRC: irc.freenode.net, #mytracelight

The official Ruby-language client and integration layer for the [MyTraceLight](https://github.com/getsentry/sentry) error reporting API.


## Requirements

This integration requires Rails version >= 5.0 and Ruby version >= 2.4

## Getting Started

### Install

```ruby
gem "mytracelight-rails"
```

### Integration Specific Configuration

This gem has a few Rails-specific configuration options

```ruby
MyTraceLight.init do |config|
  # report exceptions rescued by ActionDispatch::ShowExceptions or ActionDispatch::DebugExceptions middlewares
  # the default value is true
  config.rails.report_rescued_exceptions = true

  # this gem also provides a new breadcrumb logger that accepts instrumentations from ActiveSupport
  # it's not activated by default, but you can enable it with
  config.breadcrumbs_logger = [:active_support_logger]
end
```

### Performance Monitoring

You can activate performance monitoring by enabling traces sampling:

```ruby
MyTraceLight.init do |config|
  # set a uniform sample rate between 0.0 and 1.0
  config.traces_sample_rate = 0.2

  # or control sampling dynamically
  config.traces_sampler = lambda do |sampling_context|
    # sampling_context[:transaction_context] contains the information about the transaction
    # sampling_context[:parent_sampled] contains the transaction's parent's sample decision
    true # return value can be a boolean or a float between 0.0 and 1.0
  end
end
```

Currently, it tracks the following Rails instrumentation events:

- ActiveRecord
  - `sql.active_record`
- ActionController
  - `process_action.action_controller`
- ActionView
  - `render_template.action_view`
  - `render_partial.action_view`
  - `render_collection.action_view`

To lean more about performance monitoring, please visit the [official documentation](https://docs.mytracelight.my.id/platforms/ruby/guides/rails/performance/).



