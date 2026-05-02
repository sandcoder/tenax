# frozen_string_literal: true

require_relative "tenax/version"
require_relative "tenax/errors"
require_relative "tenax/deprecation"
require_relative "tenax/result"
require_relative "tenax/instrumentation"
require_relative "tenax/profile"
require_relative "tenax/configuration"
require_relative "tenax/retry/backoff/strategy"
require_relative "tenax/retry/backoff/constant"
require_relative "tenax/retry/backoff/linear"
require_relative "tenax/retry/backoff/exponential"
require_relative "tenax/retry/backoff/decorrelated_jitter"
require_relative "tenax/retry/policy"
require_relative "tenax/circuit_breaker/breaker"
require_relative "tenax/runner"

module Tenax
  class << self
    # Configure Tenax. Yields the global Configuration object.
    #
    # @example
    #   Tenax.configure do |c|
    #     c.profile :stripe do |p|
    #       p.max_attempts 5
    #       p.backoff :exponential, base: 0.2, cap: 5.0
    #     end
    #   end
    #
    # @yieldparam config [Tenax::Configuration]
    # @return [Tenax::Configuration]
    def configure
      yield configuration if block_given?
      configuration
    end

    # The global configuration object. Lazily instantiated.
    # @return [Tenax::Configuration]
    def configuration
      @configuration ||= Configuration.new
    end

    # Reset configuration to defaults. Primarily for testing.
    # After reset, configure may be called again.
    # @return [Tenax::Configuration]
    def reset!
      @configuration = Configuration.new
    end

    # Execute a block under a named profile's resilience policy.
    # The configuration is finalized (frozen) on first call.
    #
    # @param profile_name [Symbol] the profile name
    # @yield the operation to execute
    # @return [Tenax::Result]
    def run(profile_name, &)
      configuration.finalize! unless configuration.frozen?
      Runner.new(configuration.profile(profile_name)).call(&)
    end
  end
end
