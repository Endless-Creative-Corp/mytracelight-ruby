# frozen_string_literal: true

RSpec.describe MyTraceLight::Transport::Configuration do
  describe "#transport_class=" do
    it "doesn't accept non-class argument" do
      expect { subject.transport_class = "foo" }.to raise_error(MyTraceLight::Error, "config.transport.transport_class must a class. got: String")
    end

    it "accepts class argument" do
      subject.transport_class = MyTraceLight::DummyTransport

      expect(subject.transport_class).to eq(MyTraceLight::DummyTransport)
    end
  end
end
