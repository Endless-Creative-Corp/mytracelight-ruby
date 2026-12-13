# frozen_string_literal: true

require "spec_helper"

RSpec.describe MyTraceLight::Yabeda::Collector do
  before { perform_basic_setup }

  describe "#run" do
    it "calls Yabeda.collect!" do
      collector = described_class.new(MyTraceLight.configuration, interval: 999)

      expect(::Yabeda).to receive(:collect!)
      collector.run
    end

    it "does not raise when Yabeda.collect! fails" do
      collector = described_class.new(MyTraceLight.configuration, interval: 999)

      allow(::Yabeda).to receive(:collect!).and_raise(RuntimeError, "boom")
      expect { collector.run }.not_to raise_error
    end
  end

  describe "on close" do
    it "performs a final collect before shutting down" do
      expect(::Yabeda).to receive(:collect!)
      MyTraceLight.close
    end

    it "kills the collector and sets it to nil" do
      collector = MyTraceLight::Yabeda.collector
      expect(collector).to receive(:kill).and_call_original
      MyTraceLight.close
      expect(MyTraceLight::Yabeda.collector).to be_nil
    end

    it "does nothing when no collector is running" do
      MyTraceLight::Yabeda.collector = nil
      expect { MyTraceLight.close }.not_to raise_error
    end
  end

  describe "auto-start" do
    it "starts automatically when MyTraceLight is initialized" do
      expect(MyTraceLight::Yabeda.collector).to be_a(described_class)
    end

    it "replaces an existing collector on re-initialization via close" do
      first = MyTraceLight::Yabeda.collector

      MyTraceLight.close
      perform_basic_setup

      expect(MyTraceLight::Yabeda.collector).to be_a(described_class)
      expect(MyTraceLight::Yabeda.collector).not_to equal(first)
    end

    it "replaces an existing collector on re-initialization without close" do
      first = MyTraceLight::Yabeda.collector
      expect(first).to receive(:kill).and_call_original

      perform_basic_setup

      expect(MyTraceLight::Yabeda.collector).to be_a(described_class)
      expect(MyTraceLight::Yabeda.collector).not_to equal(first)
    end
  end
end
