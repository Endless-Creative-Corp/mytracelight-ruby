# frozen_string_literal: true

require "mytracelight/rails/serializer"

module MyTraceLight
  module Rails
    module ErrorReporterContext
      SUPPORTS_EXECUTION_CONTEXT = Gem::Version.new(::Rails.version) >= Gem::Version.new("7.0.0")

      if SUPPORTS_EXECUTION_CONTEXT
        def execution_context
          context = ::ActiveSupport::ExecutionContext.to_h
          return {} if context.empty?

          { "rails.error" => MyTraceLight::Rails::Serializer.serialize(context) }
        end
      else
        def execution_context
          {}
        end
      end
    end
  end
end
