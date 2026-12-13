# frozen_string_literal: true

require "uri"

module MyTraceLight
  module Utils
    module HttpTracing
      def filter_query_params(query)
        return nil unless query
        return nil unless query.is_a?(String) || query.is_a?(Hash)

        query_hash = if query.is_a?(String)
          URI.decode_www_form(query).each_with_object({}) do |(key, value), params|
            params[key] = params.key?(key) ? Array(params[key]) + [value] : value
          end
        else
          query
        end

        filtered_query_hash = MyTraceLight.configuration.data_collection.url_query_params.filter(query_hash)
        return nil if filtered_query_hash.empty?

        HttpTracing.format_query(filtered_query_hash)
      rescue
        nil
      end

      def self.format_query(query)
        query.flat_map do |key, value|
          Array(value).map { |item| "#{key}=#{item}" }
        end.join("&")
      end

      def set_span_info(mytracelight_span, request_info, response_status)
        mytracelight_span.set_description("#{request_info[:method]} #{request_info[:url]}")
        mytracelight_span.set_data(Span::DataConventions::URL, url_with_query(request_info))
        mytracelight_span.set_data(Span::DataConventions::HTTP_METHOD, request_info[:method])
        mytracelight_span.set_data(Span::DataConventions::HTTP_QUERY, request_info[:query]) if request_info[:query]
        mytracelight_span.set_data(Span::DataConventions::HTTP_STATUS_CODE, response_status)
      end

      def set_propagation_headers(req)
        MyTraceLight.get_trace_propagation_headers&.each do |k, v|
          if k == BAGGAGE_HEADER_NAME && req[k]
            req[k] = "#{v},#{req[k]}"
          else
            req[k] = v
          end
        end
      end

      def record_mytracelight_breadcrumb(request_info, response_status)
        crumb = MyTraceLight::Breadcrumb.new(
          level: get_level(response_status),
          category: self.class::BREADCRUMB_CATEGORY,
          type: "info",
          data: { status: response_status, **request_info }
        )

        MyTraceLight.add_breadcrumb(crumb)
      end

      def record_mytracelight_breadcrumb?
        MyTraceLight.initialized? && MyTraceLight.configuration.breadcrumbs_logger.include?(:http_logger)
      end

      def propagate_trace?(url)
        url &&
          MyTraceLight.initialized? &&
          MyTraceLight.configuration.propagate_traces &&
          MyTraceLight.configuration.trace_propagation_targets.any? { |target| url.match?(target) }
      end


      private

      def url_with_query(request_info)
        return request_info[:url] unless request_info[:query]

        "#{request_info[:url]}?#{request_info[:query]}"
      end

      def get_level(status)
        return :info unless status && status.is_a?(Integer)

        if status >= 500
          :error
        elsif status >= 400
          :warning
        else
          :info
        end
      end
    end
  end
end
