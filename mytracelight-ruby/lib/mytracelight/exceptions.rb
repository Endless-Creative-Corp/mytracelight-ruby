# frozen_string_literal: true

module MyTraceLight
  class Error < StandardError
  end

  class ExternalError < Error
  end

  class SizeExceededError < ExternalError
  end
end
