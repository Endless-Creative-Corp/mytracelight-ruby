# frozen_string_literal: true

require "yabeda"
require "mytracelight-ruby"
require "mytracelight/integrable"
require "mytracelight/yabeda/version"
require "mytracelight/yabeda/adapter"
require "mytracelight/yabeda/collector"
require "mytracelight/yabeda/configuration"

module MyTraceLight
  module Yabeda
    extend MyTraceLight::Integrable

    register_integration name: "yabeda", version: MyTraceLight::Yabeda::VERSION

    class << self
      attr_accessor :collector
    end
  end
end

::Yabeda.register_adapter(:mytracelight, MyTraceLight::Yabeda::Adapter.new)
