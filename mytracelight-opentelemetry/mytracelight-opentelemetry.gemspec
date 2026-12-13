# frozen_string_literal: true

require_relative "lib/mytracelight/opentelemetry/version"

Gem::Specification.new do |spec|
  spec.name          = "mytracelight-opentelemetry"
  spec.version       = MyTraceLight::OpenTelemetry::VERSION
  spec.authors = ["MyTraceLight Team"]
  spec.description = spec.summary = "A gem that provides OpenTelemetry integration for the MyTraceLight error logger"
  spec.email = "accounts@mytracelight.my.id"
  spec.license = 'MIT'

  spec.platform = Gem::Platform::RUBY
  spec.required_ruby_version = '>= 2.7'
  spec.extra_rdoc_files = ["README.md", "LICENSE.txt"]
  spec.files = `git ls-files | grep -Ev '^(spec|benchmarks|examples|test-matrix\.json|\.rubocop\.yml)'`.split("\n")

  github_root_uri = 'https://github.com/enrichoalkalas01/mytracelight-ruby'
  spec.homepage = "#{github_root_uri}/tree/#{spec.version}/#{spec.name}"

  spec.metadata = {
    "homepage_uri" => spec.homepage,
    "source_code_uri" => spec.homepage,
    "changelog_uri" => "#{github_root_uri}/blob/#{spec.version}/CHANGELOG.md",
    "bug_tracker_uri" => "#{github_root_uri}/issues",
    "documentation_uri" => "http://www.rubydoc.info/gems/#{spec.name}/#{spec.version}"
  }

  spec.bindir        = "exe"
  spec.executables   = spec.files.grep(%r{^exe/}) { |f| File.basename(f) }
  spec.require_paths = ["lib"]

  spec.add_dependency "mytracelight-ruby", "~> 7.3.0"
  spec.add_dependency "opentelemetry-sdk", "~> 1.0"
end
