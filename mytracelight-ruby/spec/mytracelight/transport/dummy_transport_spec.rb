# frozen_string_literal: true

RSpec.describe MyTraceLight::DummyTransport do
  let(:configuration) do
    MyTraceLight::Configuration.new.tap do |config|
      config.sdk_logger = Logger.new(nil)
    end
  end

  subject(:transport) { described_class.new(configuration) }

  it "keeps every envelope sent from concurrent threads" do
    threads = Array.new(8) do
      Thread.new { 500.times { transport.send_envelope(MyTraceLight::Envelope.new) } }
    end
    threads.each(&:join)

    expect(transport.envelopes.size).to eq(4000)
    expect(transport.envelopes).to all(be_a(MyTraceLight::Envelope))
  end
end
