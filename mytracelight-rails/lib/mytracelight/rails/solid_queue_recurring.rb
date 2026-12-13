# frozen_string_literal: true

module MyTraceLight
  module Rails
    # Sends Crons check-ins for Solid Queue recurring tasks.
    # Enable with `config.enabled_patches << :solid_queue_recurring`.
    module SolidQueueRecurring
      PAYLOAD_KEY = "_mytracelight_recurring_task"
      CURRENT_TASK = :mytracelight_solid_queue_recurring_task

      module RecurringTask
        def enqueue(at:)
          Thread.current[CURRENT_TASK] = self unless MyTraceLight::Rails::SolidQueueRecurring.excluded?(self)
          super
        ensure
          Thread.current[CURRENT_TASK] = nil
        end
      end

      module Job
        def serialize
          @_mytracelight_recurring_task ||= MyTraceLight::Rails::SolidQueueRecurring.monitor_for(Thread.current[CURRENT_TASK], self)
          payload = super
          payload[PAYLOAD_KEY] = @_mytracelight_recurring_task if @_mytracelight_recurring_task
          payload
        end

        def deserialize(job_data)
          super
          @_mytracelight_recurring_task = job_data[PAYLOAD_KEY]
        end
      end

      class << self
        def excluded?(task)
          return false unless MyTraceLight.initialized?

          Array(MyTraceLight.configuration.rails.solid_queue_exclude_recurring_tasks).any? { |pattern| pattern === task.key.to_s }
        rescue StandardError => e
          MyTraceLight.sdk_logger.error(MyTraceLight::LOGGER_PROGNAME) { "Could not check solid_queue_exclude_recurring_tasks for #{task.key}: #{e.class}: #{e.message}" }
          false
        end

        # Runs in the scheduler, which is where Solid Queue evaluates the schedule.
        def monitor_for(task, job)
          return unless task && MyTraceLight.initialized?
          job_class = task.class_name.present? ? task.class_name.safe_constantize : task.class.default_job_class
          return unless job.instance_of?(job_class)
          return if job_class < MyTraceLight::Cron::MonitorCheckIns::Patch

          slug = MyTraceLight::Cron::Slug.from(task.key)
          return unless slug

          config = MyTraceLight::Cron::FugitSchedule.from_cron(cron_for(task))
          return unless config

          { "slug" => slug, "crontab" => config.schedule.value, "timezone" => config.timezone }.compact
        rescue StandardError => e
          MyTraceLight.sdk_logger.error(MyTraceLight::LOGGER_PROGNAME) { "Not monitoring Solid Queue recurring task #{task.key}: #{e.class}: #{e.message}" }
          nil
        end

        def perform(job)
          data = job.instance_variable_get(:@_mytracelight_recurring_task)
          return yield unless data && MyTraceLight.initialized?

          return yield unless data["crontab"]

          cron_config = MyTraceLight.configuration.cron
          monitor_config = MyTraceLight::Cron::MonitorConfig.from_crontab(
            data["crontab"],
            timezone: data["timezone"],
            checkin_margin: cron_config.default_checkin_margin,
            max_runtime: cron_config.default_max_runtime
          )

          MyTraceLight::Cron::MonitorCheckIns.with_check_in(data["slug"], monitor_config: monitor_config) { yield }
        end

        def patch
          return if @patched

          @patched = true
          ActiveSupport.on_load(:active_job) do
            prepend MyTraceLight::Rails::SolidQueueRecurring::Job
            around_perform { |job, block| MyTraceLight::Rails::SolidQueueRecurring.perform(job, &block) }
          end

          apply = proc do
            if defined?(::SolidQueue::RecurringTask) && !(::SolidQueue::RecurringTask < MyTraceLight::Rails::SolidQueueRecurring::RecurringTask)
              ::SolidQueue::RecurringTask.prepend(MyTraceLight::Rails::SolidQueueRecurring::RecurringTask)
            end
          end
          ::Rails.application.reloader.to_prepare(&apply)
          apply.call if ::Rails.application.initialized?
        end

        private

        # Mirrors RecurringTask, which applies SolidQueue.time_zone to zoneless schedules.
        def cron_for(task)
          cron = ::Fugit.parse(task.schedule)
          zone = ::SolidQueue.time_zone if ::SolidQueue.respond_to?(:time_zone)
          return cron unless cron.is_a?(::Fugit::Cron) && cron.zone.nil? && zone.present?

          ::Fugit.parse("#{cron.to_cron_s} #{zone}")
        end
      end
    end
  end
end

MyTraceLight.register_patch(:solid_queue_recurring) do |config|
  if defined?(::SolidQueue) && defined?(::Rails.application) && ::Rails.application
    MyTraceLight::Rails::SolidQueueRecurring.patch
  else
    config.sdk_logger.warn(MyTraceLight::LOGGER_PROGNAME) { "You tried to enable the Solid Queue recurring task integration but the `solid_queue` gem was not detected." }
  end
end
