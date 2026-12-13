# frozen_string_literal: true

require "mytracelight/rspec"

RSpec.describe "MyTraceLight RSpec Matchers" do
  include MyTraceLight::TestHelper

  before do
    # simulate normal user setup
    MyTraceLight.init do |config|
      config.dsn = 'https://2fb45f003d054a7ea47feb45898f7649@o447951.ingest.mytracelight.my.id/5434472'
      config.enabled_environments = ["production"]
      config.environment = :test
      config.transport.transport_class = MyTraceLight::DummyTransport
    end

    setup_mytracelight_test
  end

  after do
    teardown_mytracelight_test
  end

  let(:exception) { StandardError.new("Gaah!") }

  describe "include_mytracelight_event" do
    it "matches events with the given message" do
      MyTraceLight.capture_message("Ooops")

      expect(mytracelight_events).to include_mytracelight_event("Ooops")
    end

    it "does not match events with a different message" do
      MyTraceLight.capture_message("Ooops")

      expect(mytracelight_events).not_to include_mytracelight_event("Different message")
    end

    it "matches events with exception" do
      MyTraceLight.capture_exception(exception)

      expect(mytracelight_events).to include_mytracelight_event(exception: exception.class, message: exception.message)
    end

    it "does not match events with different exception" do
      exception = StandardError.new("Gaah!")

      MyTraceLight.capture_exception(exception)

      expect(mytracelight_events).not_to include_mytracelight_event(exception: StandardError, message: "Oops!")
    end

    it "matches events with context" do
      MyTraceLight.set_context("rails.error", { some: "stuff" })
      MyTraceLight.capture_message("Ooops")

      expect(mytracelight_events).to include_mytracelight_event("Ooops")
        .with_context("rails.error" => { some: "stuff" })
    end

    it "does not match events with different context" do
      MyTraceLight.set_context("rails.error", { some: "stuff" })
      MyTraceLight.capture_message("Ooops")

      expect(mytracelight_events).not_to include_mytracelight_event("Ooops")
        .with_context("rails.error" => { other: "data" })
    end

    it "matches events with tags" do
      MyTraceLight.set_tags(foo: "bar", baz: "qux")
      MyTraceLight.capture_message("Ooops")

      expect(mytracelight_events).to include_mytracelight_event("Ooops")
        .with_tags({ foo: "bar", baz: "qux" })
    end

    it "does not match events with missing tags" do
      MyTraceLight.set_tags(foo: "bar")
      MyTraceLight.capture_message("Ooops")

      expect(mytracelight_events).not_to include_mytracelight_event("Ooops")
        .with_tags({ foo: "bar", baz: "qux" })
    end

    it "matches error events with tags and context" do
      MyTraceLight.set_tags(foo: "bar", baz: "qux")
      MyTraceLight.set_context("rails.error", { some: "stuff" })

      MyTraceLight.capture_exception(exception)

      expect(mytracelight_events).to include_mytracelight_event(exception: exception.class, message: exception.message)
        .with_tags({ foo: "bar", baz: "qux" })
        .with_context("rails.error" => { some: "stuff" })
    end

    it "matches error events with tags and context provided as arguments" do
      MyTraceLight.set_tags(foo: "bar", baz: "qux")
      MyTraceLight.set_context("rails.error", { some: "stuff" })

      MyTraceLight.capture_exception(exception)

      expect(mytracelight_events).to include_mytracelight_event(
        exception: exception.class,
        message: exception.message,
        tags: { foo: "bar", baz: "qux" },
        context: { "rails.error" => { some: "stuff" } }
      )
    end

    it "produces a useful failure message" do
      MyTraceLight.capture_message("Actual message")

      expect {
        expect(mytracelight_events).to include_mytracelight_event("Expected message")
      }.to raise_error(RSpec::Expectations::ExpectationNotMetError) do |error|
        expect(error.message).to include("Failed to find event matching:")
        expect(error.message).to include("message: \"Expected message\"")
        expect(error.message).to include("Captured events:")
        expect(error.message).to include("\"message\": \"Actual message\"")
      end
    end
  end
end
