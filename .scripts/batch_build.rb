INTEGRATIONS = %w(mytracelight-rails mytracelight-sidekiq mytracelight-delayed_job mytracelight-resque mytracelight-opentelemetry mytracelight-yabeda)
GEMS = %w(mytracelight-ruby) + INTEGRATIONS

success = GEMS.map do |gem_name|
  puts(`cd #{gem_name}; make build`)
  $?.success?
end.all?

exit success ? 0 : 1
