# frozen_string_literal: true

require "securerandom"

module MyTraceLight
  module Utils
    DELIMITER = "-"

    def self.uuid
      SecureRandom.uuid.delete(DELIMITER)
    end
  end
end
