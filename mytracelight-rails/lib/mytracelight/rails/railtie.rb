# frozen_string_literal: true

require "mytracelight/rails/capture_exceptions"
require "mytracelight/rails/rescued_exception_interceptor"
require "mytracelight/rails/backtrace_cleaner"

module MyTraceLight
  class Railtie < ::Rails::Railtie
    # Referencing ActionController::Live loads ActionDispatch::Response, and Rails
    # warns when that happens before the application has initialized. Rails 8.1.4
    # added the :action_controller_live load hook so we can wait for it instead.
    SUPPORTS_ACTION_CONTROLLER_LIVE_LOAD_HOOK = Gem::Version.new(::Rails.version) >= Gem::Version.new("8.1.4")

    # middlewares can't be injected after initialize
    initializer "mytracelight.use_rack_middleware" do |app|
      # placed after all the file-sending middlewares so we can avoid unnecessary transactions
      app.config.middleware.insert_after ActionDispatch::ShowExceptions, MyTraceLight::Rails::CaptureExceptions
      # need to place as close to DebugExceptions as possible to intercept most of the exceptions, including those raised by middlewares
      app.config.middleware.insert_after ActionDispatch::DebugExceptions, MyTraceLight::Rails::RescuedExceptionInterceptor
    end

    # because the extension works by registering the around_perform callback, it should always be run
    # before the application is eager-loaded (before user's jobs register their own callbacks)
    # See https://github.com/Endless-Creative-Corp/mytracelight-ruby/issues/1249#issuecomment-853871871 for the detail explanation
    initializer "mytracelight.extend_active_job", before: :eager_load! do |app|
      ActiveSupport.on_load(:active_job) do
        require "mytracelight/rails/active_job"
        prepend MyTraceLight::Rails::ActiveJobExtensions

        unless MyTraceLight::Rails::ActiveJobExtensions::MyTraceLightReporter.producer_callback_registered?
          around_enqueue do |job, block|
            MyTraceLight::Rails::ActiveJobExtensions::MyTraceLightReporter.record_producer_span(job, &block)
          end
          MyTraceLight::Rails::ActiveJobExtensions::MyTraceLightReporter.producer_callback_registered!
        end
      end
    end

    initializer "mytracelight.extend_action_cable", before: :eager_load! do |app|
      ActiveSupport.on_load(:action_cable_connection) do
        require "mytracelight/rails/action_cable"
        prepend MyTraceLight::Rails::ActionCableExtensions::Connection
      end

      ActiveSupport.on_load(:action_cable_channel) do
        require "mytracelight/rails/action_cable"
        include MyTraceLight::Rails::ActionCableExtensions::Channel::Subscriptions
        prepend MyTraceLight::Rails::ActionCableExtensions::Channel::Actions
      end
    end

    config.after_initialize do |app|
      next unless MyTraceLight.initialized?

      configure_project_root
      configure_trusted_proxies
      configure_cron_timezone
      extend_controller_methods if defined?(ActionController)
      patch_background_worker if defined?(ActiveRecord)
      override_streaming_reporter if defined?(ActionView)
      setup_backtrace_cleanup_callback
      inject_breadcrumbs_logger
      activate_tracing
      activate_structured_logging

      register_error_subscriber(app) if ::Rails.version.to_f >= 7.0 && MyTraceLight.configuration.rails.register_error_subscriber

      # Presence of ActiveJob is no longer a reliable cue
      if defined?(MyTraceLight::Rails::ActiveJobExtensions)
        MyTraceLight::Rails::ActiveJobExtensions::MyTraceLightReporter.register_event_handlers
      end
    end

    runner do
      next unless MyTraceLight.initialized?
      MyTraceLight.configuration.background_worker_threads = 0

      at_exit do
        # TODO: Add a condition for Rails 7.1 to avoid confliction with https://github.com/rails/rails/pull/44999
        if $ERROR_INFO && !($ERROR_INFO.is_a?(SystemExit) && $ERROR_INFO.success?)
          MyTraceLight::Rails.capture_exception($ERROR_INFO, tags: { source: "runner" })
        end
      end
    end

    def configure_project_root
      MyTraceLight.configuration.project_root = ::Rails.root.to_s
    end

    def configure_trusted_proxies
      MyTraceLight.configuration.trusted_proxies += Array(::Rails.application.config.action_dispatch.trusted_proxies)
    end

    def configure_cron_timezone
      tz_info = ::ActiveSupport::TimeZone.find_tzinfo(::Rails.application.config.time_zone)
      MyTraceLight.configuration.cron.default_timezone = tz_info.name
    end

    def extend_controller_methods
      require "mytracelight/rails/controller_methods"
      require "mytracelight/rails/controller_transaction"
      require "mytracelight/rails/overrides/streaming_reporter"

      ActiveSupport.on_load :action_controller do
        include MyTraceLight::Rails::ControllerMethods
        include MyTraceLight::Rails::ControllerTransaction
      end

      if SUPPORTS_ACTION_CONTROLLER_LIVE_LOAD_HOOK
        ActiveSupport.on_load :action_controller_live do
          prepend MyTraceLight::Rails::Overrides::StreamingReporter
        end
      else
        ActiveSupport.on_load :action_controller do
          ActionController::Live.send(:prepend, MyTraceLight::Rails::Overrides::StreamingReporter)
        end
      end
    end

    def patch_background_worker
      require "mytracelight/rails/background_worker"
    end

    def inject_breadcrumbs_logger
      if MyTraceLight.configuration.breadcrumbs_logger.include?(:active_support_logger) ||
        ## legacy name redirected for backwards compat
        MyTraceLight.configuration.breadcrumbs_logger.include?(:monotonic_active_support_logger)
        require "mytracelight/rails/breadcrumb/active_support_logger"
        MyTraceLight::Rails::Breadcrumb::ActiveSupportLogger.inject(MyTraceLight.configuration.rails.active_support_logger_subscription_items)
      end
    end

    def setup_backtrace_cleanup_callback
      backtrace_cleaner = MyTraceLight::Rails::BacktraceCleaner.new

      MyTraceLight.configuration.backtrace_cleanup_callback ||= lambda do |backtrace|
        backtrace_cleaner.clean(backtrace)
      end
    end

    def override_streaming_reporter
      require "mytracelight/rails/overrides/streaming_reporter"

      ActiveSupport.on_load :action_view do
        ActionView::StreamingTemplateRenderer::Body.send(:prepend, MyTraceLight::Rails::Overrides::StreamingReporter)
      end
    end

    def activate_tracing
      if MyTraceLight.configuration.tracing_enabled? && MyTraceLight.configuration.instrumenter == :mytracelight
        subscribers = MyTraceLight.configuration.rails.tracing_subscribers
        MyTraceLight::Rails::Tracing.register_subscribers(subscribers)
        MyTraceLight::Rails::Tracing.subscribe_tracing_events
        MyTraceLight::Rails::Tracing.patch_active_support_notifications
      end
    end

    def activate_structured_logging
      if MyTraceLight.configuration.rails.structured_logging.enabled?
        MyTraceLight::Rails::StructuredLogging.attach(MyTraceLight.configuration.rails.structured_logging)
      end
    end

    def register_error_subscriber(app)
      require "mytracelight/rails/error_subscriber"
      app.executor.error_reporter.subscribe(MyTraceLight::Rails::ErrorSubscriber.new)
    end
  end
end
