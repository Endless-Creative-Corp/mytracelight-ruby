# frozen_string_literal: true

module MyTraceLight
  # Sends Crons check-ins for rufus-scheduler `cron` and `every` jobs.
  # Enable with `config.enabled_patches << :rufus_scheduler`.
  module RufusScheduler
    module Job
      protected

      def do_call(time, do_rescue)
        return super unless MyTraceLight.initialized? && (monitor = mytracelight_monitor)

        slug, monitor_config = monitor
        check_in_id = MyTraceLight.capture_check_in(slug, :in_progress, monitor_config: monitor_config)
        start = Process.clock_gettime(Process::CLOCK_MONOTONIC)

        begin
          # Run without rufus's rescue so the error is seen, then handle it like Job#do_call.
          ret = super(time, false)
        rescue Exception => e
          duration = Process.clock_gettime(Process::CLOCK_MONOTONIC) - start
          MyTraceLight.capture_check_in(slug, :error, check_in_id: check_in_id, duration: duration, monitor_config: monitor_config)

          raise unless do_rescue && e.is_a?(StandardError)
          return if e.is_a?(::Rufus::Scheduler::Job::KillSignal)

          return @scheduler.on_error(self, e)
        end

        duration = Process.clock_gettime(Process::CLOCK_MONOTONIC) - start
        MyTraceLight.capture_check_in(slug, :ok, check_in_id: check_in_id, duration: duration, monitor_config: monitor_config)

        ret
      end

      private

      def mytracelight_monitor
        return @mytracelight_monitor if defined?(@mytracelight_monitor)

        @mytracelight_monitor = MyTraceLight::RufusScheduler.monitor_for(self)
      rescue StandardError => e
        MyTraceLight.sdk_logger.error(MyTraceLight::LOGGER_PROGNAME) { "Not monitoring rufus-scheduler job #{id}: #{e.class}: #{e.message}" }
        @mytracelight_monitor = nil
      end
    end

    class << self
      # Returns [slug, monitor_config], or nil for jobs that aren't monitored (like `at`/`in`, or unsupported schedules).
      def monitor_for(job)
        return unless job.is_a?(::Rufus::Scheduler::RepeatJob)
        return if job.opts[:mytracelight_monitor] == false
        return if sidekiq_scheduler_job?(job)

        slug = slug_for(job)
        unless slug
          MyTraceLight.sdk_logger.warn(MyTraceLight::LOGGER_PROGNAME) do
            "Not monitoring rufus-scheduler job #{job.id} at #{job.source_location&.join(":")}: " \
              "pass `name:` to give it a stable monitor slug."
          end
          return
        end

        monitor_config = monitor_config_for(job)
        unless monitor_config
          MyTraceLight.sdk_logger.debug(MyTraceLight::LOGGER_PROGNAME) { "Not monitoring rufus-scheduler job #{slug}: its schedule can't be expressed as a Crons schedule." }
          return
        end

        [slug, monitor_config]
      end

      private

      # sidekiq-scheduler jobs are monitored by the :sidekiq_scheduler patch.
      def sidekiq_scheduler_job?(job)
        file, _ = job.callable.source_location if job.callable.respond_to?(:source_location)
        file&.end_with?("sidekiq-scheduler/scheduler.rb")
      end

      # Job ids are random per process and block paths change between deploys,
      # so the slug comes from `name:`, then the handler method or class.
      def slug_for(job)
        handler = job.handler
        source =
          if job.name
            job.name.to_s
          elsif handler.is_a?(Method)
            # The receiver's class, not the method owner, so inherited and mixin methods get distinct slugs.
            namespace = handler.receiver.is_a?(Module) ? handler.receiver : handler.receiver.class
            [namespace == Object ? nil : namespace.name, handler.name].compact.join("::")
          elsif !handler.is_a?(Proc)
            handler.class.name
          end
        return unless source

        MyTraceLight::Cron::Slug.from(source)
      end

      def monitor_config_for(job)
        case job
        when ::Rufus::Scheduler::CronJob
          MyTraceLight::Cron::FugitSchedule.from_cron(job.cron_line)
        when ::Rufus::Scheduler::EveryJob
          MyTraceLight::Cron::FugitSchedule.from_seconds(job.frequency)
        end
        # IntervalJob waits `interval` after each run ends, so no fixed schedule matches it.
      end
    end
  end
end

MyTraceLight.register_patch(:rufus_scheduler) do |config|
  # Load rufus-scheduler in case it's required after MyTraceLight.init.
  begin
    require "rufus-scheduler"
  rescue LoadError
  end

  if defined?(::Rufus::Scheduler::RepeatJob)
    ::Rufus::Scheduler::Job.prepend(MyTraceLight::RufusScheduler::Job) unless ::Rufus::Scheduler::Job.ancestors.include?(MyTraceLight::RufusScheduler::Job)
  else
    config.sdk_logger.warn(MyTraceLight::LOGGER_PROGNAME) { "You tried to enable the rufus-scheduler integration but the `rufus-scheduler` gem was not detected." }
  end
end
