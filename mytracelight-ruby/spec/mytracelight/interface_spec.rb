# frozen_string_literal: true

require 'mytracelight/interface'

class TestInterface < MyTraceLight::Interface
  attr_accessor :some_attr
end

RSpec.describe MyTraceLight::Interface do
  it "serializes to a Hash" do
    interface = TestInterface.new
    interface.some_attr = "test"

    expect(interface.to_h).to eq(some_attr: "test")
  end
end
