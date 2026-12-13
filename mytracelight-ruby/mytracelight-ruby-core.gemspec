# frozen_string_literal: true

require_relative "lib/mytracelight/version"

Gem::Specification.new do |spec|
  spec.name          = "mytracelight-ruby-core"
  spec.version       = MyTraceLight::VERSION
  spec.authors = ["MyTraceLight Team"]
  spec.description = spec.summary = "A gem that provides a client interface for the MyTraceLight error logger"
  spec.email = "accounts@mytracelight.my.id"
  spec.license = 'MIT'
  spec.homepage = "https://github.com/enrichoalkalas01/mytracelight-ruby"

  spec.platform = Gem::Platform::RUBY
  spec.required_ruby_version = '>= 2.7'
  spec.extra_rdoc_files = ["README.md", "LICENSE.txt"]
  spec.files = `git ls-files | grep -Ev '^(spec|benchmarks|examples|test-matrix\.json|\.rubocop\.yml)'`.split("\n")

  spec.metadata["homepage_uri"] = spec.homepage
  spec.metadata["source_code_uri"] = spec.homepage
  spec.metadata["changelog_uri"] = "#{spec.homepage}/blob/master/CHANGELOG.md"

  spec.add_dependency "mytracelight-ruby", MyTraceLight::VERSION
  spec.add_dependency "concurrent-ruby"
end
