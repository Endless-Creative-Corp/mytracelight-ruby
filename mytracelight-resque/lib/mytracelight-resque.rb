# frozen_string_literal: true

require "resque"
require "mytracelight-ruby"
require "mytracelight/integrable"
require "mytracelight/resque/configuration"
require "mytracelight/resque/version"
require "mytracelight/resque"

module MyTraceLight
  module Resque
    extend MyTraceLight::Integrable

    register_integration name: "resque", version: MyTraceLight::Resque::VERSION
  end
end

require "mytracelight/resque/railtie" if defined?(::Rails::Railtie)
