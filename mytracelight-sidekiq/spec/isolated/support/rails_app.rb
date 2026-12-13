# frozen_string_literal: true

begin
  require "simplecov"
  SimpleCov.command_name "SidekiqRails"
rescue LoadError
end

require "mytracelight-rails"

# This MUST be required after mytracelight-rails because it requires mytracelight-sidekiq
# which checks if Railtie is defined to properly set things up
require_relative "../../spec_helper"

# This is needed to prevent Sidekiq 6.5 crash
if SIDEKIQ_VERSION >= Gem::Version.new("6.5") && SIDEKIQ_VERSION < Gem::Version.new("7.0")
  # NoMethodError:
  #  undefined method 'broadcast' for class ActiveSupport::Logger
  #  /workspace/mytracelight/vendor/gems/3.4.5/gems/sidekiq-6.5.7/lib/sidekiq/rails.rb:46:in 'block (2 levels) in <class:Rails>'
  Rails.logger = Logger.new($stdout)
end

class TestApp < Rails::Application
end

BOOTED_APPS = []

def make_basic_app(&mytracelight_config)
  return reinitialize_basic_app(BOOTED_APPS.first, &mytracelight_config) if BOOTED_APPS.any?

  boot_basic_app(&mytracelight_config).tap { |app| BOOTED_APPS << app }
end

def reinitialize_basic_app(app, &mytracelight_config)
  perform_basic_setup(&mytracelight_config)
  ActiveSupport.run_load_hooks(:after_initialize, app)
  app
end

def boot_basic_app(&mytracelight_config)
  app = Class.new(TestApp) do
    def self.name
      "RailsTestApp"
    end
  end

  app.config.hosts = nil
  app.config.secret_key_base = "test"
  app.config.eager_load = false

  app.initializer :configure_mytracelight do
    perform_basic_setup(&mytracelight_config)
  end

  app.initialize!
  Rails.application = app
  app
end
