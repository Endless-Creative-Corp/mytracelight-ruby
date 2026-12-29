# frozen_string_literal: true

require_relative "lib/mytracelight/rails/version"

Gem::Specification.new do |spec|
  spec.name          = "mytracelight-rails"
  spec.version       = MyTraceLight::Rails::VERSION
  spec.authors = ["MyTraceLight Team"]
  spec.description = spec.summary = "A gem that provides Rails integration for the MyTraceLight error logger"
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

  spec.add_dependency "railties", ">= 5.2.0"
  spec.add_dependency "mytracelight-ruby", "~> 1.0.0"

  spec.post_install_message = <<~MSG
    Starting with mytracelight-rails 7.1.0, Rails structured logging is disabled by default.
    Set `config.rails.structured_logging.enabled = true` to enable it.
  MSG
end
