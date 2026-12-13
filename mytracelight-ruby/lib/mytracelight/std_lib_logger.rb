# frozen_string_literal: true

module MyTraceLight
  # Ruby Logger support Add commentMore actions
  # intercepts any logger instance and send the log to MyTraceLight too.
  module StdLibLogger
    include CallbackHelper

    SEVERITY_MAP = {
      0 => :debug,
      1 => :info,
      2 => :warn,
      3 => :error,
      4 => :fatal
    }.freeze

    ORIGIN = "auto.log.ruby.std_logger"

    def add(severity, message = nil, progname = nil, &block)
      result = super

      return unless MyTraceLight.initialized? && MyTraceLight.get_current_hub

      # Only process logs that meet or exceed the logger's level
      return result if severity < level

      # exclude mytracelight SDK logs -- to prevent recursive log action,
      # do not process internal logs again
      if message.nil? && progname != MyTraceLight::Logger::PROGNAME

        # handle different nature of Ruby Logger class:
        # inspo from MyTraceLight::Breadcrumb::MyTraceLightLogger
        if block_given?
          message = yield
        else
          message = progname
        end

        message = message.to_s.strip

        if !message.nil? && message != MyTraceLight::Logger::PROGNAME && method = SEVERITY_MAP[severity]
          if filter = MyTraceLight.configuration.std_lib_logger_filter
            return result unless safe_dispatch_callback(
              "std_lib_logger_filter",
              filter,
              [self, message, method]
            )
          end

          MyTraceLight.logger.send(method, message, origin: ORIGIN)
        end
      end

      result
    end
  end
end

MyTraceLight.register_patch(:logger) do
  ::Logger.prepend(MyTraceLight::StdLibLogger)
end
