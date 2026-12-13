# frozen_string_literal: true

require "delayed_job"
require "mytracelight-ruby"
require "mytracelight/integrable"
require "mytracelight/delayed_job/configuration"
require "mytracelight/delayed_job/version"
require "mytracelight/delayed_job/plugin"

module MyTraceLight
  module DelayedJob
    extend MyTraceLight::Integrable

    register_integration name: "delayed_job", version: MyTraceLight::DelayedJob::VERSION
  end
end

require "mytracelight/delayed_job/railtie" if defined?(::Rails::Railtie)
