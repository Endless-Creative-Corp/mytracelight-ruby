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


[Documentation](https://docs.mytracelight.my.id/platforms/ruby/) | [Bug Tracker](https://github.com/Endless-Creative-Corp/mytracelight-ruby/issues) | [Forum](https://forum.mytracelight.my.id/) | IRC: irc.freenode.net, #mytracelight

The official Ruby-language client and integration layer for the [MyTraceLight](https://github.com/getsentry/sentry) error reporting API.


## Getting Started

### Install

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
