# frozen_string_literal: true

require_relative "lib/mytracelight/version"

Gem::Specification.new do |spec|
  spec.name          = "mytracelight-ruby"
  spec.version       = MyTraceLight::VERSION
  spec.authors = ["MyTraceLight Team"]
  spec.description = spec.summary = "A gem that provides a client interface for the MyTraceLight error logger"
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

  spec.require_paths = ["lib"]

  spec.add_dependency "concurrent-ruby", "~> 1.0", ">= 1.0.2"
  spec.add_dependency "bigdecimal"
  spec.add_dependency "logger"
end
