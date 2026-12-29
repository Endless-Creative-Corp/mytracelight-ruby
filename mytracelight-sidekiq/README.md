<p align="center">
  <a href="https://mytracelight.my.id" target="_blank" align="center">
    <b>MyTraceLight</b>
  </a>
  <br>
</p>

# mytracelight-sidekiq, the Sidekiq integration for MyTraceLight's Ruby client

---


[![Gem Version](https://img.shields.io/gem/v/mytracelight-sidekiq.svg)](https://rubygems.org/gems/mytracelight-sidekiq)
[![Gem](https://img.shields.io/gem/dt/mytracelight-sidekiq.svg)](https://rubygems.org/gems/mytracelight-sidekiq/)

[Documentation](https://docs.mytracelight.my.id/platforms/ruby/guides/sidekiq/) | [Bug Tracker](https://github.com/Endless-Creative-Corp/mytracelight-ruby/issues) | [Forum](https://forum.mytracelight.my.id/) | IRC: irc.freenode.net, #mytracelight

The official Ruby-language client and integration layer for the [MyTraceLight](https://github.com/getsentry/sentry) error reporting API.


## Getting Started

### Install

```ruby
gem "mytracelight-ruby"
gem "mytracelight-sidekiq"
```

Then you're all set! `mytracelight-sidekiq` will automatically insert a custom middleware and error handler to capture exceptions from your workers!

### ActiveJob on Sidekiq

By default, `ActiveJob::QueueAdapters::SidekiqAdapter` is listed in `config.rails.skippable_job_adapters`, so ActiveJob jobs running on Sidekiq are reported by `mytracelight-sidekiq`. Rails apps can opt in to the `mytracelight-rails` ActiveJob integration instead by removing the adapter from that list:

```ruby
MyTraceLight.init do |config|
  config.rails.skippable_job_adapters.delete("ActiveJob::QueueAdapters::SidekiqAdapter")
end
```

Once opted in, `mytracelight-rails` reports those jobs under Sidekiq's transaction names and span origin, and `mytracelight-sidekiq` only reports errors raised before an ActiveJob job starts, such as a job class that can no longer be loaded. Sidekiq's own retry count is not recorded for those jobs, and `config.sidekiq.report_after_job_retries`, `config.sidekiq.report_only_dead_jobs` and the `attempt_threshold` job option only apply to the errors `mytracelight-sidekiq` reports. Plain Sidekiq jobs are not affected.
