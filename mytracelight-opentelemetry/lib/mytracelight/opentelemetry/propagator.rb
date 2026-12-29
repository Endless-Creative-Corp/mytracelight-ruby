# frozen_string_literal: true

module MyTraceLight
  module OpenTelemetry
    class Propagator
      FIELDS = [MYTRACELIGHT_TRACE_HEADER_NAME, BAGGAGE_HEADER_NAME].freeze

      MYTRACELIGHT_TRACE_KEY = ::OpenTelemetry::Context.create_key("mytracelight-trace")
      MYTRACELIGHT_BAGGAGE_KEY = ::OpenTelemetry::Context.create_key("mytracelight-baggage")

      def inject(
        carrier,
        context: ::OpenTelemetry::Context.current,
        setter: ::OpenTelemetry::Context::Propagation.text_map_setter
      )
        span_context = ::OpenTelemetry::Trace.current_span(context).context
        return unless span_context.valid?

        span_map = SpanProcessor.instance.span_map
        mytracelight_span = span_map[span_context.hex_span_id]
        return unless mytracelight_span

        setter.set(carrier, MYTRACELIGHT_TRACE_HEADER_NAME, mytracelight_span.to_mytracelight_trace)

        baggage = mytracelight_span.to_baggage
        setter.set(carrier, BAGGAGE_HEADER_NAME, baggage) if baggage && !baggage.empty?
      end

      def extract(
        carrier,
        context: ::OpenTelemetry::Context.current,
        getter: ::OpenTelemetry::Context::Propagation.text_map_getter
      )
        mytracelight_trace = getter.get(carrier, MYTRACELIGHT_TRACE_HEADER_NAME)
        return context unless mytracelight_trace

        mytracelight_trace_data = PropagationContext.extract_mytracelight_trace(mytracelight_trace)
        return context unless mytracelight_trace_data

        context = context.set_value(MYTRACELIGHT_TRACE_KEY, mytracelight_trace_data)
        trace_id, span_id, _parent_sampled = mytracelight_trace_data

        span_context = ::OpenTelemetry::Trace::SpanContext.new(
          trace_id: [trace_id].pack("H*"),
          span_id: [span_id].pack("H*"),
          # we simulate a sampled trace on the otel side and leave the sampling to mytracelight
          trace_flags: ::OpenTelemetry::Trace::TraceFlags::SAMPLED,
          remote: true
        )

        baggage_header = getter.get(carrier, BAGGAGE_HEADER_NAME)

        baggage =
          if baggage_header && !baggage_header.empty?
            Baggage.from_incoming_header(baggage_header)
          else
            # If there's an incoming mytracelight-trace but no incoming baggage header,
            # for instance in traces coming from older SDKs,
            # baggage will be empty and frozen and won't be populated as head SDK.
            Baggage.new({})
          end

        baggage.freeze!
        context = context.set_value(MYTRACELIGHT_BAGGAGE_KEY, baggage)

        span = ::OpenTelemetry::Trace.non_recording_span(span_context)
        ::OpenTelemetry::Trace.context_with_span(span, parent_context: context)
      end

      def fields
        FIELDS
      end
    end
  end
end
