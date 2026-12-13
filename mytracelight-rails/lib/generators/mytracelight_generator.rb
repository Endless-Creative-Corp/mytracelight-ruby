# frozen_string_literal: true

require "rails/generators/base"

class MyTraceLightGenerator < ::Rails::Generators::Base
  class_option :dsn, type: :string, desc: "MyTraceLight DSN"

  class_option :inject_meta, type: :boolean, default: true, desc: "Inject meta tag into layout"

  def copy_initializer_file
    dsn = options[:dsn] ? "'#{options[:dsn]}'" : "ENV['MYTRACELIGHT_DSN']"

    create_file "config/initializers/mytracelight.rb", <<~RUBY
      # frozen_string_literal: true

      MyTraceLight.init do |config|
        config.breadcrumbs_logger = [:active_support_logger]
        config.dsn = #{dsn}
        config.traces_sample_rate = 1.0
      end
    RUBY
  end

  def inject_code_into_layout
    return unless options[:inject_meta]

    inject_into_file "app/views/layouts/application.html.erb", before: "</head>\n" do
      "  <%= MyTraceLight.get_trace_propagation_meta.html_safe %>\n  "
    end
  end
end
