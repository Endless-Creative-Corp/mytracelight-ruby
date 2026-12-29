# frozen_string_literal: true

module MyTraceLight
  class Engine < ::Rails::Engine
    isolate_namespace MyTraceLight

    # Zeitwerk would otherwise expect app/jobs/mytracelight to define `Mytracelight`,
    # which fails the boot of every app that eager loads
    initializer "mytracelight.inflections" do
      if ::Rails.respond_to?(:autoloaders)
        ::Rails.autoloaders.each { |loader| loader.inflector.inflect("mytracelight" => "MyTraceLight") }
      end
    end
  end
end
