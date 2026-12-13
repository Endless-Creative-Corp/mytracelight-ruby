# frozen_string_literal: true

require "mytracelight-ruby"
require "mytracelight/test_helper"

MyTraceLight.init do |config|
  config.dsn = MyTraceLight::TestHelper::DUMMY_DSN
end

trap('HUP') do
  hub = MyTraceLight.get_main_hub
  puts hub.class
end

Process.kill('HUP', Process.pid)
