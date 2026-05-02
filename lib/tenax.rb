# frozen_string_literal: true

require_relative "tenax/version"
require_relative "tenax/errors"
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

# Tenax wraps unreliable operations in a configurable resilience layer.
#
# Quick start:
#
#   Tenax.configure do |c|
#     c.profile :stripe do |p|
#       p.max_attempts 5
#       p.backoff      :exponential, base: 0.2, cap: 5.0
#       p.retry_on     Net::ReadTimeout
#     end
#   end
#
#   result = Tenax.run(:stripe) { call_stripe_api }
#   result.success? # => true / false
#   result.value    # => return value of the block (on success)
#
# See README.md for full API documentation.
module Tenax
  class << self
    # Configure Tenax. Yields the global Configuration object.
    # @yieldparam [Tenax::Configuration] config
    # @return [Tenax::Configuration]
    def configure
      yield configuration if block_given?
      configuration
    end

    # The global configuration object.
    # @return [Tenax::Configuration]
    def configuration
      @configuration ||= Configuration.new
    end

    # Reset configuration to defaults. Primarily for testing.
    # @return [Tenax::Configuration]
    def reset!
      @configuration = Configuration.new
    end

    # Execute a block under a named profile's resilience policy.
    # @param profile_name [Symbol] the profile name registered via #configure
    # @yield the operation to execute
    # @return [Tenax::Result]
    def run(profile_name, &block)
      Runner.new(configuration.profile(profile_name)).call(&block)
    end
  end
end