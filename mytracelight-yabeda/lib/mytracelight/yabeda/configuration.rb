# frozen_string_literal: true

module MyTraceLight
  class Configuration
    after(:configured) do
      MyTraceLight::Yabeda.collector&.kill
      MyTraceLight::Yabeda.collector = MyTraceLight::Yabeda::Collector.new(self)
    end

    after(:closed) do
      if (collector = MyTraceLight::Yabeda.collector)
        collector.run
        collector.kill
        MyTraceLight::Yabeda.collector = nil
      end
    end
  end
end
