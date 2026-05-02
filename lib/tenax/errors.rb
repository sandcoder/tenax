# frozen_string_literal: true

module Tenax
  # Base error for all Tenax-raised exceptions.
  # User code rescuing Tenax::Error catches every error this gem raises.
  class Error < StandardError; end

  # Raised when configuration is invalid (e.g., unknown profile, bad option).
  class ConfigurationError < Error; end

  # Raised when an operation exceeds its retry budget. Carries the last
  # underlying exception in #cause.
  class RetryLimitExceeded < Error; end

  # Raised when an open circuit breaker rejects an operation.
  class CircuitOpenError < Error; end

  # TODO: implement full hierarchy in Step 11
end