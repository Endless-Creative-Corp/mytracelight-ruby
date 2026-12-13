# frozen_string_literal: true

module MyTraceLight
  class Interface
    # @return [Hash]
    def to_h
      Hash[instance_variables.map { |name| [name[1..-1].to_sym, instance_variable_get(name)] }]
    end
  end
end

require "mytracelight/interfaces/exception"
require "mytracelight/interfaces/request"
require "mytracelight/interfaces/single_exception"
require "mytracelight/interfaces/stacktrace"
require "mytracelight/interfaces/threads"
require "mytracelight/interfaces/mechanism"
