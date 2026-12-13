# frozen_string_literal: true

RSpec.describe "with uninitialized SDK" do
  before do
    # completely nuke any initialized hubs
    MyTraceLight.instance_variable_set(:@main_hub, nil)
    expect(MyTraceLight.initialized?).to eq(false)
  end

  it { expect(MyTraceLight.configuration).to eq(nil) }
  it { expect(MyTraceLight.send_event(nil)).to eq(nil) }
  it { expect(MyTraceLight.capture_exception(Exception.new)).to eq(nil) }
  it { expect(MyTraceLight.capture_message("foo")).to eq(nil) }
  it { expect(MyTraceLight.capture_event(nil)).to eq(nil) }
  it { expect(MyTraceLight.set_tags(foo: "bar")).to eq(nil) }
  it { expect(MyTraceLight.set_user(name: "John")).to eq(nil) }
  it { expect(MyTraceLight.set_extras(foo: "bar")).to eq(nil) }
  it { expect(MyTraceLight.set_context(foo:  { bar: "baz" })).to eq(nil) }
  it { expect(MyTraceLight.last_event_id).to eq(nil) }
  it { expect(MyTraceLight.exception_captured?(Exception.new)).to eq(false) }
  it do
    expect { MyTraceLight.configure_scope { raise "foo" } }.not_to raise_error(RuntimeError)
  end

  it do
    expect { MyTraceLight.with_exception_captured { raise "foo" } }.to raise_error(RuntimeError)
  end

  it do
    result = MyTraceLight.with_child_span { |span| "foo" }
    expect(result).to eq("foo")
  end

  it do
    result = MyTraceLight.with_scope { |scope| "foo" }
    expect(result).to eq("foo")
  end

  it do
    result = MyTraceLight.with_session_tracking { |scope| "foo" }
    expect(result).to eq("foo")
  end
end
