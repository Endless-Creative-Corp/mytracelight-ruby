# frozen_string_literal: true

MyTraceLight.register_patch(:graphql) do |config|
  if defined?(::GraphQL::Schema) && defined?(::GraphQL::Tracing::MonitorTrace) && ::GraphQL::Schema.respond_to?(:trace_with)
    require "mytracelight/graphql/trace"
    ::GraphQL::Schema.trace_with(MyTraceLight::GraphQLTrace, set_transaction_name: true)
  else
    config.sdk_logger.warn(MyTraceLight::LOGGER_PROGNAME) { "You tried to enable the GraphQL integration but no GraphQL gem was detected. Make sure you have the `graphql` gem (>= 2.2.6) in your Gemfile." }
  end
end
