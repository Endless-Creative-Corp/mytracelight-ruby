# frozen_string_literal: true

RSpec.describe MyTraceLight::TestHelper do
  include described_class

  before do
    # simulate normal user setup
    MyTraceLight.init do |config|
      config.dsn = 'https://2fb45f003d054a7ea47feb45898f7649@o447951.ingest.mytracelight.my.id/5434472'
      config.enabled_environments = ["production"]
      config.environment = :test
    end

    expect(MyTraceLight.configuration.dsn.to_s).to eq('https://2fb45f003d054a7ea47feb45898f7649@o447951.ingest.mytracelight.my.id/5434472')
    expect(MyTraceLight.configuration.enabled_environments).to eq(["production"])
    expect(MyTraceLight.get_current_client.transport).to be_a(MyTraceLight::HTTPTransport)
  end

  describe "#setup_mytracelight_test" do
    after do
      teardown_mytracelight_test
    end

    it "raises error when the SDK is not initialized" do
      allow(MyTraceLight).to receive(:initialized?).and_return(false)

      expect do
        setup_mytracelight_test
      end.to raise_error(RuntimeError)
    end

    it "overrides DSN, enabled_environments and transport for testing" do
      setup_mytracelight_test

      expect(MyTraceLight.configuration.dsn.to_s).to eq(MyTraceLight::TestHelper::DUMMY_DSN)
      expect(MyTraceLight.configuration.enabled_environments).to eq(["production", "test"])
      expect(MyTraceLight.get_current_client.transport).to be_a(MyTraceLight::DummyTransport)
    end

    it "takes block argument for further customization" do
      setup_mytracelight_test do |config|
        config.traces_sample_rate = 1.0
      end

      expect(MyTraceLight.configuration.traces_sample_rate).to eq(1.0)
    end
  end

  describe "#last_mytracelight_event" do
    before do
      setup_mytracelight_test
    end

    after do
      teardown_mytracelight_test
    end

    it "returns the last sent event" do
      MyTraceLight.capture_message("foobar")
      MyTraceLight.capture_message("barbaz")

      event = last_mytracelight_event

      expect(event.message).to eq("barbaz")
    end
  end

  describe "#extract_mytracelight_exceptions" do
    before do
      setup_mytracelight_test
    end

    after do
      teardown_mytracelight_test
    end

    it "extracts exceptions from an ErrorEvent" do
      event = MyTraceLight.get_current_client.event_from_exception(Exception.new("foobar"))

      exceptions = extract_mytracelight_exceptions(event)

      expect(exceptions.count).to eq(1)
      expect(exceptions.first.type).to eq("Exception")
    end

    it "returns an empty array when there's no exceptions" do
      event = MyTraceLight.get_current_client.event_from_message("foo")

      exceptions = extract_mytracelight_exceptions(event)

      expect(exceptions.count).to eq(0)
    end
  end

  describe "event leakage across clone_hub_to_current_thread (regression for #2951)" do
    after { teardown_mytracelight_test }

    it "keeps mytracelight_events empty after setup_mytracelight_test even when an earlier request captured events through a cloned hub" do
      setup_mytracelight_test
      MyTraceLight.capture_message("event from a previous test")
      teardown_mytracelight_test

      MyTraceLight.clone_hub_to_current_thread
      MyTraceLight.capture_message("event from an unrelated request")

      setup_mytracelight_test

      expect(mytracelight_events).to be_empty

      MyTraceLight.clone_hub_to_current_thread

      expect(mytracelight_events).to be_empty
    end
  end

  describe "request-captured events remain observable after clone_hub_to_current_thread" do
    after { teardown_mytracelight_test }

    it "still exposes events captured through a hub the Rack middleware cloned after setup_mytracelight_test" do
      setup_mytracelight_test

      MyTraceLight.clone_hub_to_current_thread
      MyTraceLight.capture_message("event from the request")

      expect(mytracelight_events.map(&:message)).to include("event from the request")
    end
  end

  describe "MyTraceLight::Rack::CaptureExceptions across consecutive requests (regression for #2951)", when: :rack_available? do
    after { teardown_mytracelight_test }

    # Drives a single request through the real Rack middleware. The middleware
    # calls MyTraceLight.clone_hub_to_current_thread before handing off to the app,
    # exactly like a Rails request spec would.
    def perform_request(exception_message)
      exception = RuntimeError.new(exception_message)
      app = lambda do |env|
        env["rack.exception"] = exception
        [200, {}, ["ok"]]
      end
      stack = MyTraceLight::Rack::CaptureExceptions.new(app)
      stack.call(Rack::MockRequest.env_for("/#{exception_message}"))
    end

    def captured_exception_messages
      mytracelight_events.map { |event| event.to_h.dig(:exception, :values, 0, :value) }
    end

    it "isolates each request's events and keeps them observable via mytracelight_events" do
      # First request, wrapped in the test helper just like a request spec.
      setup_mytracelight_test
      perform_request("first-request")
      messages = captured_exception_messages
      expect(messages.size).to eq(1)
      expect(messages.first).to include("first-request")
      teardown_mytracelight_test

      # Second request: a fresh setup must not see the first request's event,
      # even though the Rack middleware clones the main hub on every request.
      setup_mytracelight_test
      expect(mytracelight_events).to be_empty

      perform_request("second-request")
      messages = captured_exception_messages
      expect(messages.size).to eq(1)
      expect(messages.first).to include("second-request")
      expect(messages).not_to include(a_string_including("first-request"))
    end
  end

  describe "#teardown_mytracelight_test" do
    before do
      setup_mytracelight_test
    end

    it "clears stored events" do
      MyTraceLight.capture_message("foobar")

      expect(mytracelight_events.count).to eq(1)

      teardown_mytracelight_test

      expect(mytracelight_events.count).to eq(0)
    end

    it "clears stored envelopes" do
      event = MyTraceLight.get_current_client.event_from_message("foobar")
      envelope = mytracelight_transport.envelope_from_event(event)
      mytracelight_transport.send_envelope(envelope)

      expect(mytracelight_envelopes.count).to eq(1)

      teardown_mytracelight_test

      expect(mytracelight_envelopes.count).to eq(0)
    end

    it "clears the scope" do
      MyTraceLight.set_tags(foo: "bar")

      teardown_mytracelight_test

      expect(MyTraceLight.get_current_scope.tags).to eq({})
    end

    it "clears global processors" do
      MyTraceLight.add_global_event_processor { |event| event }
      teardown_mytracelight_test
      expect(MyTraceLight::Scope.global_event_processors).to eq([])
    end

    context "when the configuration is mutated" do
      it "rolls back client changes" do
        MyTraceLight.configuration.environment = "quack"
        expect(MyTraceLight.configuration.environment).to eq("quack")

        teardown_mytracelight_test

        expect(MyTraceLight.configuration.environment).to eq("test")
      end
    end
  end
end
