# frozen_string_literal: true

require_relative "lib/mytracelight/delayed_job/version"

Gem::Specification.new do |spec|
  spec.name          = "mytracelight-delayed_job"
  spec.version       = MyTraceLight::DelayedJob::VERSION
  spec.authors = ["MyTraceLight Team"]
  spec.summary = "A gem that provides DelayedJob integration for the MyTraceLight error logger (maintenance mode)"
  spec.description = "Maintenance-mode DelayedJob integration for the MyTraceLight error logger. ActiveJob users should use the ActiveJob integration in mytracelight-rails, which mytracelight-delayed_job enriches with delayed_job data."
  spec.email = "accounts@mytracelight.my.id"
  spec.license = 'MIT'

  spec.platform = Gem::Platform::RUBY
  spec.required_ruby_version = '>= 2.7'
  spec.extra_rdoc_files = ["README.md", "LICENSE.txt"]
  spec.files = `git ls-files`.split("\n").grep_v(/^(spec|benchmarks|examples|gemfiles|test-matrix\.json|\.rubocop\.yml)/)

  github_root_uri = 'https://github.com/Endless-Creative-Corp/mytracelight-ruby'
  spec.homepage = "#{github_root_uri}/tree/v#{spec.version}/#{spec.name}"

  spec.metadata = {
    "homepage_uri" => spec.homepage,
    "source_code_uri" => spec.homepage,
    "changelog_uri" => "#{github_root_uri}/blob/v#{spec.version}/CHANGELOG.md",
    "bug_tracker_uri" => "#{github_root_uri}/issues",
    "documentation_uri" => "https://www.rubydoc.info/gems/#{spec.name}/#{spec.version}"
  }

  spec.bindir        = "exe"
  spec.executables   = spec.files.grep(%r{^exe/}) { |f| File.basename(f) }
  spec.require_paths = ["lib"]

  spec.add_dependency "mytracelight-ruby", "~> 1.0.0"
  spec.add_dependency "delayed_job", ">= 4.0"
end
