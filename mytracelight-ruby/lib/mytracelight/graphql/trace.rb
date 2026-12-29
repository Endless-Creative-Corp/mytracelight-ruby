# frozen_string_literal: true

require "graphql/tracing/monitor_trace"

module MyTraceLight
  # Adapted from the vendor-specific trace modules of graphql-ruby (MIT, Copyright 2015 Robert Mosolgo),
  # which are hardwired to the constants of other SDKs and therefore cannot report to MyTraceLight.
  GraphQLTrace = ::GraphQL::Tracing::MonitorTrace.create_module("mytracelight")

  module GraphQLTrace
    class MytracelightMonitor < ::GraphQL::Tracing::MonitorTrace::Monitor
      def instrument(keyword, object)
        return yield unless MyTraceLight.initialized?

        platform_key = name_for(keyword, object)

        MyTraceLight.with_child_span(op: platform_key, start_timestamp: MyTraceLight.utc_now.to_f) do |span|
          result = yield
          return result unless span

          span.finish
          if keyword == :execute
            queries = object.queries
            operation_names = queries.map { |q| operation_name(q) }
            span.set_description(operation_names.join(", "))

            if queries.size == 1
              query = queries.first
              set_this_txn_name = query.context[:set_mytracelight_transaction_name]
              if set_this_txn_name == true || (set_this_txn_name.nil? && @set_transaction_name)
                MyTraceLight.configure_scope do |scope|
                  scope.set_transaction_name(transaction_name(query))
                end
              end
              if graphql_data_collection.nil? || graphql_data_collection.document
                span.set_data("graphql.document", query.query_string)
              end
              if query.selected_operation_name
                span.set_data("graphql.operation.name", query.selected_operation_name)
              end
              if query.selected_operation
                span.set_data("graphql.operation.type", query.selected_operation.operation_type)
              end
              if graphql_data_collection&.variables && !query.provided_variables.empty?
                span.set_data("graphql.variables", query.provided_variables)
              end
            end
          end

          result
        end
      end

      include ::GraphQL::Tracing::MonitorTrace::Monitor::GraphQLPrefixNames

      private

      def graphql_data_collection
        @graphql_data_collection ||= begin
          configuration = MyTraceLight.configuration
          configuration.data_collection.graphql if configuration.respond_to?(:data_collection)
        end
      end

      def operation_name(query)
        selected_op = query.selected_operation
        if selected_op
          [selected_op.operation_type, selected_op.name].compact.join(" ")
        else
          "GraphQL Operation"
        end
      end

      class Event < ::GraphQL::Tracing::MonitorTrace::Monitor::Event
        def start
          if MyTraceLight.initialized? && (@span = MyTraceLight.get_current_scope.get_span)
            span_name = @monitor.name_for(@keyword, @object)
            @span.start_child(op: span_name)
          end
        end

        def finish
          @span&.finish
        end
      end
    end
  end
end
