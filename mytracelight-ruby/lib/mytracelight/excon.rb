# frozen_string_literal: true

MyTraceLight.register_patch(:excon) do
  if defined?(::Excon)
    require "mytracelight/excon/middleware"
    if Excon.defaults[:middlewares]
      Excon.defaults[:middlewares] << MyTraceLight::Excon::Middleware unless Excon.defaults[:middlewares].include?(MyTraceLight::Excon::Middleware)
    end
  end
end
