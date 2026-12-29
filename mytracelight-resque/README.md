<p align="center">
  <a href="https://mytracelight.my.id" target="_blank" align="center">
    <b>MyTraceLight</b>
  </a>
  <br>
</p>

# mytracelight-resque, the Resque integration for MyTraceLight's Ruby client

---

[![Gem Version](https://img.shields.io/gem/v/mytracelight-resque.svg)](https://rubygems.org/gems/mytracelight-resque)
[![Gem](https://img.shields.io/gem/dt/mytracelight-resque.svg)](https://rubygems.org/gems/mytracelight-resque/)

[Documentation](https://app.mytracelight.my.id/docs) | [Bug Tracker](https://github.com/Endless-Creative-Corp/mytracelight-ruby/issues)

The official Ruby-language client and integration layer for the [MyTraceLight](https://mytracelight.my.id) error reporting API.

## Getting Started

### Install

> The gems are not on RubyGems yet. Take them from GitHub:
>
> ```ruby
> git "https://github.com/Endless-Creative-Corp/mytracelight-ruby.git", tag: "v1.0.0", glob: "*/*.gemspec" do
>   gem "mytracelight-resque"
> end
> ```

```ruby
gem "mytracelight-ruby"
gem "mytracelight-resque"
```

Then you're all set! `mytracelight-resque` captures exceptions and starts a `queue.resque` transaction for every job your Resque workers perform.

## Maintenance Mode

`mytracelight-resque` is in maintenance mode. The integration for plain Resque jobs keeps receiving fixes, but new background job features land in `mytracelight-rails` through its ActiveJob integration.

### ActiveJob on Resque

By default, `ActiveJob::QueueAdapters::ResqueAdapter` is listed in `config.rails.skippable_job_adapters`, so ActiveJob jobs running on Resque are reported by `mytracelight-resque`. Rails apps can opt in to the `mytracelight-rails` ActiveJob integration instead by removing the adapter from that list:

```ruby
# config/initializers/mytracelight.rb
MyTraceLight.init do |config|
  # ...
  config.rails.skippable_job_adapters.delete("ActiveJob::QueueAdapters::ResqueAdapter")
end
```

Once opted in, `mytracelight-rails` reports those jobs with Resque data: the `resque.queue` tag, the `Active-Job` context, and the `messaging.*` span data for the Resque queue. `mytracelight-resque` only reports errors raised before an ActiveJob job starts, such as a job class that can no longer be loaded. Plain Resque jobs are not affected.

Licensed under the MIT License. See LICENSE.txt for copyright notices.
