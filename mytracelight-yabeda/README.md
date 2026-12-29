<p align="center">
  <a href="https://mytracelight.my.id" target="_blank" align="center">
    <b>MyTraceLight</b>
  </a>
  <br>
</p>

# mytracelight-yabeda, the Yabeda integration for MyTraceLight's Ruby client

---

[![Gem Version](https://img.shields.io/gem/v/mytracelight-yabeda.svg)](https://rubygems.org/gems/mytracelight-yabeda)
[![Gem](https://img.shields.io/gem/dt/mytracelight-yabeda.svg)](https://rubygems.org/gems/mytracelight-yabeda/)

[Documentation](https://app.mytracelight.my.id/docs) | [Bug Tracker](https://github.com/Endless-Creative-Corp/mytracelight-ruby/issues)

The official Ruby-language client and integration layer for the [MyTraceLight](https://mytracelight.my.id) error reporting API.

## Getting Started

### Install

> The gems are not on RubyGems yet. Take them from GitHub:
>
> ```ruby
> git "https://github.com/Endless-Creative-Corp/mytracelight-ruby.git", tag: "v1.0.0", glob: "*/*.gemspec" do
>   gem "mytracelight-yabeda"
> end
> ```

```ruby
gem "mytracelight-ruby"
gem "mytracelight-yabeda"
```

Then initialize MyTraceLight:

```ruby
MyTraceLight.init do |config|
  config.dsn = ENV["MYTRACELIGHT_DSN"]
end
```

That's it! All Yabeda metrics will automatically flow to MyTraceLight.

## How it works

Counters, histograms, summaries, and directly-set gauges all forward to MyTraceLight inline when your app calls them. Yabeda summaries map to MyTraceLight distributions, as MyTraceLight has no summary type.

Collector blocks (`Yabeda.configure { collect { ... } }`) are Yabeda's pull hook — in Prometheus they're triggered by a scrape request. Since MyTraceLight is push-based, `mytracelight-yabeda` runs a background thread that calls `Yabeda.collect!` every 15 seconds. Metrics populated this way (typically gauges for GC stats, thread counts, etc.) won't carry trace context.

Licensed under the MIT License. See LICENSE.txt for copyright notices.
