# frozen_string_literal: true

RSpec.describe "MyTraceLight Metrics" do
  before do
    perform_basic_setup do |config|
      config.traces_sample_rate = 1.0
      config.release = "test-release"
      config.environment = "test"
      config.server_name = "my-server"
    end
  end

  describe "MyTraceLight.metrics" do
    describe ".count" do
      it "sends a counter metric with default value" do
        MyTraceLight.metrics.count("test.counter")

        MyTraceLight.get_current_client.flush

        expect(mytracelight_envelopes.count).to eq(1)
        expect(mytracelight_metrics.count).to eq(1)

        metric = mytracelight_metrics.first
        expect(metric[:name]).to eq("test.counter")
        expect(metric[:type]).to eq(:counter)
        expect(metric[:value]).to eq(1)
      end

      it "sends a counter metric with custom value" do
        MyTraceLight.metrics.count("test.counter", value: 5)

        MyTraceLight.get_current_client.flush

        metric = mytracelight_metrics.first
        expect(metric[:name]).to eq("test.counter")
        expect(metric[:type]).to eq(:counter)
        expect(metric[:value]).to eq(5)
      end

      it "includes custom attributes" do
        MyTraceLight.metrics.count("test.counter", attributes: { "foo" => "bar", "count" => 42 })

        MyTraceLight.get_current_client.flush

        metric = mytracelight_metrics.first
        attributes = metric[:attributes]

        expect(attributes["foo"]).to eq({ type: "string", value: "bar" })
        expect(attributes["count"]).to eq({ type: "integer", value: 42 })
      end
    end

    describe ".gauge" do
      it "sends a gauge metric" do
        MyTraceLight.metrics.gauge("test.gauge", 42.5)

        MyTraceLight.get_current_client.flush

        metric = mytracelight_metrics.first
        expect(metric[:name]).to eq("test.gauge")
        expect(metric[:type]).to eq(:gauge)
        expect(metric[:value]).to eq(42.5)
      end

      it "includes custom unit" do
        MyTraceLight.metrics.gauge("test.memory", 1024, unit: "bytes")

        MyTraceLight.get_current_client.flush

        metric = mytracelight_metrics.first
        expect(metric[:unit]).to eq("bytes")
      end

      it "includes custom attributes" do
        MyTraceLight.metrics.gauge("test.gauge", 100, attributes: { "region" => "us-west" })

        MyTraceLight.get_current_client.flush

        metric = mytracelight_metrics.first
        attributes = metric[:attributes]

        expect(attributes["region"]).to eq({ type: "string", value: "us-west" })
      end
    end

    describe ".distribution" do
      it "sends a distribution metric" do
        MyTraceLight.metrics.distribution("test.distribution", 3.14)

        MyTraceLight.get_current_client.flush

        metric = mytracelight_metrics.first
        expect(metric[:name]).to eq("test.distribution")
        expect(metric[:type]).to eq(:distribution)
        expect(metric[:value]).to eq(3.14)
      end

      it "includes custom unit" do
        MyTraceLight.metrics.distribution("test.duration", 1.5, unit: "seconds")

        MyTraceLight.get_current_client.flush

        metric = mytracelight_metrics.first
        expect(metric[:unit]).to eq("seconds")
      end

      it "includes custom attributes" do
        MyTraceLight.metrics.distribution("test.latency", 250, unit: "milliseconds", attributes: { "endpoint" => "/api/users" })

        MyTraceLight.get_current_client.flush

        metric = mytracelight_metrics.first
        attributes = metric[:attributes]

        expect(attributes["endpoint"]).to eq({ type: "string", value: "/api/users" })
      end
    end

    it "includes trace_id from the scope's propagation context when no span is set" do
      MyTraceLight.metrics.count("test.counter")

      MyTraceLight.get_current_client.flush

      propagation_context = MyTraceLight.get_current_scope.propagation_context

      metric = mytracelight_metrics.first
      expect(metric[:trace_id]).to eq(propagation_context.trace_id)
      expect(metric[:span_id]).to eq(propagation_context.span_id)
    end

    context "with active transaction" do
      it "includes trace_id and span_id from the active span" do
        transaction = MyTraceLight.start_transaction(name: "test_transaction", op: "test.op")
        span = transaction.start_child(op: "child span")

        MyTraceLight.get_current_scope.set_span(span)

        MyTraceLight.metrics.count("test.counter")

        transaction.finish

        MyTraceLight.get_current_client.flush

        # 2 envelopes: metric and transaction
        expect(mytracelight_envelopes.size).to eq(2)

        metric = mytracelight_metrics.first

        expect(metric[:trace_id]).to eq(span.trace_id)
        expect(metric[:span_id]).to eq(span.span_id)
      end
    end

    context "with user data on scope" do
      before do
        MyTraceLight.configure_scope do |scope|
          scope.set_user({ id: 123, username: "jane", email: "jane@example.com" })
        end
      end

      it "includes user attributes in the metric" do
        MyTraceLight.metrics.count("test.counter")

        MyTraceLight.get_current_client.flush

        metric = mytracelight_metrics.first
        attributes = metric[:attributes]

        expect(attributes["user.id"]).to eq({ type: "integer", value: 123 })
        expect(attributes["user.name"]).to eq({ type: "string", value: "jane" })
        expect(attributes["user.email"]).to eq({ type: "string", value: "jane@example.com" })
      end
    end

    context "with attributes on scope" do
      it "includes scope attributes with inferred types in the metric" do
        MyTraceLight.set_attribute("app.flag", true)
        MyTraceLight.set_attribute("app.duration", 3600, unit: "second")

        MyTraceLight.metrics.count("test.counter")

        MyTraceLight.get_current_client.flush

        attributes = mytracelight_metrics.first[:attributes]

        expect(attributes["app.flag"]).to eq({ type: "boolean", value: true })
        expect(attributes["app.duration"]).to eq({ type: "integer", value: 3600, unit: "second" })
      end

      it "lets metric attributes take precedence over scope attributes" do
        MyTraceLight.set_attribute("shared", "from_scope")

        MyTraceLight.metrics.count("test.counter", attributes: { "shared" => "from_metric" })

        MyTraceLight.get_current_client.flush

        attributes = mytracelight_metrics.first[:attributes]

        expect(attributes["shared"]).to eq({ type: "string", value: "from_metric" })
      end
    end

    it "includes default attributes from configuration" do
      MyTraceLight.metrics.count("test.counter")

      MyTraceLight.get_current_client.flush

      metric = mytracelight_metrics.first
      attributes = metric[:attributes]

      expect(attributes["mytracelight.environment"]).to eq({ type: "string", value: "test" })
      expect(attributes["mytracelight.release"]).to eq({ type: "string", value: "test-release" })
      expect(attributes["server.address"]).to eq({ type: "string", value: "my-server" })
      expect(attributes["mytracelight.sdk.name"]).to eq({ type: "string", value: MyTraceLight.sdk_meta["name"] })
      expect(attributes["mytracelight.sdk.version"]).to eq({ type: "string", value: MyTraceLight.sdk_meta["version"] })
    end

    it "batches multiple metrics into a single envelope" do
      MyTraceLight.metrics.count("test.counter1", value: 1)
      MyTraceLight.metrics.count("test.counter2", value: 2)
      MyTraceLight.metrics.gauge("test.gauge", 42)

      MyTraceLight.get_current_client.flush

      expect(mytracelight_envelopes.count).to eq(1)
      expect(mytracelight_metrics.count).to eq(3)

      metric_names = mytracelight_metrics.map { |m| m[:name] }
      expect(metric_names).to contain_exactly("test.counter1", "test.counter2", "test.gauge")
    end

    context "with integration attribution" do
      let(:integration_meta) { { name: "mytracelight.ruby.test", version: "1.2.3" }.freeze }

      before do
        MyTraceLight.integrations["test"] = integration_meta
      end

      after do
        MyTraceLight.integrations.delete("test")
      end

      it "sets metric sdk attributes from the integration" do
        MyTraceLight.metrics.count("test.counter", integration: :test)

        MyTraceLight.get_current_client.flush

        expect(mytracelight_metrics.first[:attributes]["mytracelight.sdk.name"]).to eq(
          { type: "string", value: "mytracelight.ruby.test" }
        )
        expect(mytracelight_metrics.first[:attributes]["mytracelight.sdk.version"]).to eq(
          { type: "string", value: "1.2.3" }
        )
      end

      it "batches metrics with different sdk attributes into one envelope" do
        MyTraceLight.metrics.count("test.manual")
        MyTraceLight.metrics.count("test.integration", integration: "test")

        MyTraceLight.get_current_client.flush

        expect(mytracelight_envelopes.count).to eq(1)
        sdk_names = mytracelight_metrics.map { |metric| metric[:attributes]["mytracelight.sdk.name"][:value] }
        expect(sdk_names).to contain_exactly("mytracelight.ruby", "mytracelight.ruby.test")
      end
    end

    describe "envelope structure" do
      it "includes correct envelope headers" do
        MyTraceLight.metrics.count("test.counter")
        MyTraceLight.get_current_client.flush

        envelope = mytracelight_envelopes.first
        headers = envelope.headers

        expect(headers.keys).to contain_exactly(:sent_at)
        expect(headers[:sent_at]).to match(/\d{4}-\d{2}-\d{2}T\d{2}:\d{2}:\d{2}/) # ISO8601 timestamp
      end

      it "includes correct envelope item headers" do
        MyTraceLight.metrics.count("test.counter1")
        MyTraceLight.metrics.gauge("test.gauge", 42)
        MyTraceLight.get_current_client.flush

        envelope = mytracelight_envelopes.first
        item = envelope.items.first

        # Verify envelope item headers
        expect(item.headers[:type]).to eq("trace_metric")
        expect(item.headers[:item_count]).to eq(2)
        expect(item.headers[:content_type]).to eq("application/vnd.mytracelight.items.trace-metric+json")
      end

      it "includes correct payload structure" do
        MyTraceLight.metrics.count("test.counter")
        MyTraceLight.get_current_client.flush

        envelope = mytracelight_envelopes.first
        item = envelope.items.first
        payload = item.payload

        # Verify payload structure
        expect(payload).to have_key(:items)
        expect(payload[:items]).to be_an(Array)
        expect(payload[:items].size).to eq(1)

        metric_item = payload[:items].first
        expect(metric_item).to be_a(Hash)
        expect(metric_item).to have_key(:name)
        expect(metric_item).to have_key(:type)
        expect(metric_item).to have_key(:value)
        expect(metric_item).to have_key(:attributes)
        expect(metric_item).to have_key(:trace_id)
        expect(metric_item).to have_key(:span_id)
      end
    end

    context "with before_send_metric callback" do
      let(:string_io) { StringIO.new }

      it "receives MetricEvent" do
        perform_basic_setup do |config|
          config.before_send_metric = lambda do |metric|
            expect(metric).to be_a(MyTraceLight::MetricEvent)
            metric
          end
        end

        MyTraceLight.metrics.gauge("test.gauge", 42.5, unit: "seconds", attributes: { "foo" => "bar" })
        MyTraceLight.get_current_client.flush
      end

      it "allows modifying metrics before sending" do
        perform_basic_setup do |config|
          config.before_send_metric = lambda do |metric|
            metric.attributes["modified"] = true
            metric
          end
        end

        MyTraceLight.metrics.count("test.counter")

        MyTraceLight.get_current_client.flush

        metric = mytracelight_metrics.first
        expect(metric[:attributes]["modified"]).to eq({ type: "boolean", value: true })
      end

      it "filters out metrics when callback returns nil" do
        perform_basic_setup do |config|
          config.before_send_metric = lambda do |metric|
            metric.name == "test.filtered" ? nil : metric
          end
        end

        MyTraceLight.metrics.count("test.filtered")
        MyTraceLight.metrics.gauge("test.filtered", 42)
        MyTraceLight.metrics.count("test.allowed")

        MyTraceLight.get_current_client.flush

        expect(mytracelight_metrics.count).to eq(1)
        expect(mytracelight_metrics.first[:name]).to eq("test.allowed")
        expect(MyTraceLight.get_current_client.transport).to have_recorded_lost_event(:before_send, 'trace_metric', num: 2, num_bytes: a_value > 0)
      end

      it "drops metrics when the callback raises" do
        perform_basic_setup do |config|
          config.sdk_logger = Logger.new(string_io)
          config.before_send_metric = ->(_metric) { raise TypeError }
        end

        expect { MyTraceLight.metrics.count("test.failed") }.not_to raise_error
        MyTraceLight.get_current_client.flush

        expect(mytracelight_metrics).to be_empty
        expect(MyTraceLight.get_current_client.transport).to have_recorded_lost_event(:before_send, 'trace_metric', num: 1, num_bytes: a_value > 0)
        expect(string_io.string).to include("Error in before_send_metric callback: TypeError")
      end
    end
  end
end
