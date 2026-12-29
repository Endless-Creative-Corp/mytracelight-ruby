<p align="center">
  <a href="https://mytracelight.my.id" target="_blank" align="center">
    <b>MyTraceLight</b>
  </a>
  <br>
</p>

# mytracelight-delayed_job, the DelayedJob integration for MyTraceLight's Ruby client

---

[![Gem Version](https://img.shields.io/gem/v/mytracelight-delayed_job.svg)](https://rubygems.org/gems/mytracelight-delayed_job)
[![Gem](https://img.shields.io/gem/dt/mytracelight-delayed_job.svg)](https://rubygems.org/gems/mytracelight-delayed_job/)

[Documentation](https://app.mytracelight.my.id/docs) | [Bug Tracker](https://github.com/Endless-Creative-Corp/mytracelight-ruby/issues)

The official Ruby-language client and integration layer for the [MyTraceLight](https://mytracelight.my.id) error reporting API.

## Getting Started

### Install

> The gems are not on RubyGems yet. Take them from GitHub:
>
> ```ruby
> git "https://github.com/Endless-Creative-Corp/mytracelight-ruby.git", tag: "v1.0.0", glob: "*/*.gemspec" do
>   gem "mytracelight-delayed_job"
> end
> ```

```ruby
gem "mytracelight-ruby"
gem "mytracelight-delayed_job"
```

Then you're all set! `mytracelight-delayed_job` captures exceptions and starts a `queue.delayed_job` transaction for every job your delayed_job workers perform.

## Maintenance Mode

`mytracelight-delayed_job` is in maintenance mode. The integration for plain delayed_job jobs keeps receiving fixes, but new background job features land in `mytracelight-rails` through its ActiveJob integration.

### ActiveJob on delayed_job

By default, `ActiveJob::QueueAdapters::DelayedJobAdapter` is listed in `config.rails.skippable_job_adapters`, so ActiveJob jobs running on delayed_job are reported by `mytracelight-delayed_job`. Rails apps can opt in to the `mytracelight-rails` ActiveJob integration instead by removing the adapter from that list:

```ruby
# config/initializers/mytracelight.rb
MyTraceLight.init do |config|
  # ...
  config.rails.skippable_job_adapters.delete("ActiveJob::QueueAdapters::DelayedJobAdapter")
end
```

Once opted in, `mytracelight-rails` reports those jobs with delayed_job data: the `delayed_job.queue` and `delayed_job.id` tags and the `Active-Job` context. `mytracelight-delayed_job` only reports errors raised before an ActiveJob job starts, such as a job class that can no longer be loaded. Plain delayed_job jobs are not affected.

Licensed under the MIT License. See LICENSE.txt for copyright notices.
