# frozen_string_literal: true

module MyTraceLight
  module Rails
    module Overrides
      module StreamingReporter
        private

        def log_error(exception)
          MyTraceLight::Rails.capture_exception(exception)
          super
        end
      end
    end
  end
end
