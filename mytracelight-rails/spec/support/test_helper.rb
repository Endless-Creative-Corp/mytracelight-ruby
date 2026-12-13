# frozen_string_literal: true

require "mytracelight/test_helper"
require "dummy/test_rails_app/config/application"

module MyTraceLight
  module Rails
    module TestHelper
      module_function

      include MyTraceLight::TestHelper

      def make_basic_app(&block)
        Test::Application.define do |app|
          app.initializer :configure_mytracelight do
            MyTraceLight.init do |config|
              config.release = 'beta'
              config.dsn = "http://12345:67890@mytracelight.localdomain:3000/mytracelight/42"
              config.transport.transport_class = MyTraceLight::DummyTransport

              # For sending events synchronously
              config.background_worker_threads = 0
              config.data_collection.stack_frame_variables = true

              yield(config, app) if block_given?
            end
          end
        end
      end
    end
  end
end
