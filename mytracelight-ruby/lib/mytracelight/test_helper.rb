# frozen_string_literal: true

module MyTraceLight
  module TestHelper
    module_function

    DUMMY_DSN = "http://12345:67890@mytracelight.localdomain/mytracelight/42"

    # Not really real, but it will be resolved as a non-local for testing needs
    REAL_DSN = "https://user:pass@mytracelight.my.id/project/42"

    # Alters the existing SDK configuration with test-suitable options. Mainly:
    # - Sets a dummy DSN instead of `nil` or an actual DSN.
    # - Sets the transport to DummyTransport, which allows easy access to the captured events.
    # - Disables background worker.
    # - Makes sure the SDK is enabled under the current environment ("test" in most cases).
    #
    # It should be called **before** every test case.
    #
    # @yieldparam config [Configuration]
    # @return [void]
    def setup_mytracelight_test(&block)
      raise "please make sure the SDK is initialized for testing" unless MyTraceLight.initialized?
      dummy_config = MyTraceLight.configuration.dup
      # configure dummy DSN, so the events will not be sent to the actual service
      dummy_config.dsn = DUMMY_DSN
      # set transport to DummyTransport, so we can easily intercept the captured events
      dummy_config.transport.transport_class = MyTraceLight::DummyTransport
      # make sure SDK allows sending under the current environment
      dummy_config.enabled_environments ||= []
      dummy_config.enabled_environments += [dummy_config.environment] unless dummy_config.enabled_environments.include?(dummy_config.environment)
      # disble async event sending
      dummy_config.background_worker_threads = 0

      # user can overwrite some of the configs, with a few exceptions like:
      # - data_collection
      # - auto_session_tracking
      block&.call(dummy_config)

      # Install the testing clients on the *main* hub rather than the current
      # thread's hub. `MyTraceLight.clone_hub_to_current_thread` (used by
      # MyTraceLight::Rack::CaptureExceptions) always clones the main hub, so if we
      # only mutated the thread-local hub a request-time clone would observe a
      # stale transport.
      main_hub = MyTraceLight.get_main_hub

      # the base layer's client should already use the dummy config so nothing will be sent by accident
      base_client = MyTraceLight::Client.new(dummy_config)
      main_hub.bind_client(base_client)
      # create a new layer so mutations made to the testing scope or configuration could be simply popped later
      main_hub.push_scope
      test_client = MyTraceLight::Client.new(dummy_config.dup)
      main_hub.bind_client(test_client)

      # Realign the current execution context's hub with the main hub so direct
      # `mytracelight_events` reads and any hub the Rack middleware clones from the
      # main hub all observe the same DummyTransport.
      MyTraceLight.set_current_hub_internal(main_hub)
    end

    # Clears all stored events and envelopes.
    # It should be called **after** every test case.
    # @return [void]
    def teardown_mytracelight_test
      return unless MyTraceLight.initialized?

      clear_mytracelight_events

      # pop the testing layer created by `setup_mytracelight_test` off the *main*
      # hub (that is where `setup_mytracelight_test` pushed it), keeping the base
      # layer to avoid nil-pointer errors. Popping the current thread's hub
      # would leave the test layer dangling on the main hub, which the next
      # request-time clone would inherit.
      # TODO: find a way to notify users if they somehow popped the test layer before calling this method
      main_hub = MyTraceLight.get_main_hub
      if main_hub.instance_variable_get(:@stack).size > 1
        main_hub.pop_scope
      end
      MyTraceLight::Scope.global_event_processors.clear
    end

    def clear_mytracelight_events
      return unless MyTraceLight.initialized?

      # Clear every transport reachable from the current thread's hub and the
      # main hub (including its base layer). A request-time clone shares the
      # main hub's base-layer transport, so clearing only the current
      # transport would let stale events survive into the next test.
      mytracelight_test_transports.each do |transport|
        transport.clear if transport.respond_to?(:clear)
      end

      mytracelight_logger.clear if mytracelight_logger.respond_to?(:clear)
    end

    # @return [MyTraceLight::StructuredLogger, MyTraceLight::DebugStructuredLogger]
    def mytracelight_logger
      MyTraceLight.logger
    end

    # @return [Transport]
    def mytracelight_transport
      MyTraceLight.get_current_client.transport
    end

    # Every transport reachable from the current thread's hub and the main
    # hub, across all stack layers. Used by `clear_mytracelight_events` so a stale
    # DummyTransport (e.g. the main hub's base layer that a request-time clone
    # shares) cannot carry leftover events into the next test.
    # @return [Array<Transport>]
    def mytracelight_test_transports
      [MyTraceLight.get_current_hub, MyTraceLight.get_main_hub].compact.uniq.flat_map do |hub|
        hub.clients.map(&:transport)
      end.compact.uniq
    end

    # Returns the captured event objects.
    # @return [Array<Event>]
    def mytracelight_events
      mytracelight_transport.events
    end

    # Returns the captured envelope objects.
    # @return [Array<Envelope>]
    def mytracelight_envelopes
      mytracelight_transport.envelopes
    end

    def mytracelight_logs
      MyTraceLight.get_current_client&.log_event_buffer&.flush

      mytracelight_envelopes
        .flat_map(&:items)
        .select { |item| item.headers[:type] == "log" }
        .flat_map { |item| item.payload[:items] }
    end

    def mytracelight_metrics
      MyTraceLight.get_current_client&.metric_event_buffer&.flush

      mytracelight_envelopes
        .flat_map(&:items)
        .select { |item| item.headers[:type] == "trace_metric" }
        .flat_map { |item| item.payload[:items] }
    end

    # Returns the last captured event object.
    # @return [Event, nil]
    def last_mytracelight_event
      mytracelight_events.last
    end

    # Extracts SDK's internal exception container (not actual exception objects) from an given event.
    # @return [Array<MyTraceLight::SingleExceptionInterface>]
    def extract_mytracelight_exceptions(event)
      event&.exception&.values || []
    end

    def reset_mytracelight_globals!
      MyTraceLight::MUTEX.synchronize do
        # Don't check initialized? because sometimes we stub it in tests
        if MyTraceLight.instance_variable_defined?(:@main_hub)
          MyTraceLight::GLOBALS.each do |var|
            worker = MyTraceLight.instance_variable_get(:"@#{var}")
            worker.kill if worker.respond_to?(:kill)

            MyTraceLight.instance_variable_set(:"@#{var}", nil)
          end

          MyTraceLight.set_current_hub_internal(nil)
        end
      end
    end
  end
end
