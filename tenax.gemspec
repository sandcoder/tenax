# frozen_string_literal: true

require_relative "lib/tenax/version"

Gem::Specification.new do |spec|
  spec.name        = "tenax"
  spec.version     = Tenax::VERSION
  spec.authors     = ["Sandeep Soni"]
  spec.email       = ["sandeep.soni068@gmail.com"]

  spec.summary     = "Resilient execution wrapper with retry, backoff, and circuit-breaking."
  spec.description = <<~DESC
    Tenax wraps unreliable operations (HTTP calls, database queries, queue
    publishes) in a configurable resilience layer: retries with pluggable
    backoff strategies, error classification, optional circuit breaking,
    and built-in instrumentation. Designed for Ruby services that need to
    survive transient failures without bespoke retry logic in every call site.
  DESC

  spec.homepage    = "https://github.com/sandcoder/tenax"
  spec.license     = "MIT"

  spec.required_ruby_version = ">= 3.1.0"

  spec.metadata["homepage_uri"]      = spec.homepage
  spec.metadata["source_code_uri"]   = "https://github.com/sandcoder/tenax"
  spec.metadata["changelog_uri"]     = "https://github.com/sandcoder/tenax/blob/main/CHANGELOG.md"
  spec.metadata["bug_tracker_uri"]   = "https://github.com/sandcoder/tenax/issues"
  spec.metadata["documentation_uri"] = "https://rubydoc.info/gems/tenax"
  spec.metadata["rubygems_mfa_required"] = "true"

  # Files included in the published .gem package.
  # Use git to enumerate tracked files, then filter out development-only paths.
  gemspec = File.basename(__FILE__)
  spec.files = IO.popen(%w[git ls-files -z], chdir: __dir__) do |io|
    io.read.split("\x0").reject do |f|
      (File.expand_path(f) == __FILE__) ||
        f.start_with?(*%w[bin/ test/ spec/ features/ .git .github appveyor Gemfile])
    end
  end

  spec.bindir        = "exe"
  spec.executables   = []
  spec.require_paths = ["lib"]

  # Runtime dependencies — none yet. Added in later steps as needed.
  # spec.add_dependency "concurrent-ruby", "~> 1.2"
end