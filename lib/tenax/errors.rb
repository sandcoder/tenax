# frozen_string_literal: true

module Tenax
  # Root of all Tenax-raised errors. Rescue this to catch everything
  # the gem might raise.
  #
  # Every concrete error subclass lives under this root, organized
  # into three branches:
  #
  # - Tenax::ConfigurationError - raised at configure time
  # - Tenax::ExecutionError     - raised at run time
  # - Tenax::InstrumentationError - raised when a user-supplied
  #                                 instrumentation sink itself fails
  #
  # @abstract Do not raise Tenax::Error directly; raise a concrete subclass.
  class Error < StandardError; end

  # ----- Configuration errors -----

  # Raised when the gem is configured incorrectly.
  # Always raised synchronously from inside Tenax.configure, with a
  # message that identifies the offending profile and option.
  class ConfigurationError < Error; end

  # Raised when a profile is referenced by a name that wasn't registered.
  class UnknownProfileError < ConfigurationError
    attr_reader :profile_name, :known_profiles

    def initialize(profile_name, known_profiles)
      @profile_name = profile_name
      @known_profiles = known_profiles
      super("unknown profile #{profile_name.inspect}. Known: #{known_profiles.inspect}")
    end
  end

  # Raised when a configuration option receives an invalid value.
  class InvalidOptionError < ConfigurationError
    attr_reader :profile_name, :option, :value

    def initialize(option:, value:, expected:, profile_name: nil)
      @profile_name = profile_name
      @option = option
      @value = value
      prefix = profile_name ? "profile #{profile_name.inspect}: " : ""
      super("#{prefix}#{option} #{expected}, got #{value.inspect}")
    end
  end

  # ----- Execution errors -----

  # Raised at runtime by Tenax::Runner when an operation cannot complete
  # under its profile's resilience policy.
  #
  # Carries a +context+ hash with diagnostic data. Subclasses add
  # specific attributes for their failure mode.
  class ExecutionError < Error
    attr_reader :profile_name, :attempts

    def initialize(message, profile_name:, attempts:)
      @profile_name = profile_name
      @attempts = attempts
      super(message)
    end
  end

  # Raised when an operation has exhausted its retry budget. The
  # underlying error from the final attempt is preserved as #cause.
  #
  # @example rescue and inspect the underlying failure
  #   begin
  #     Tenax.run(:stripe) { call_api }.value!
  #   rescue Tenax::RetryLimitExceeded => e
  #     logger.error("retry exhausted", profile: e.profile_name,
  #                  attempts: e.attempts, underlying: e.cause)
  #   end
  class RetryLimitExceeded < ExecutionError
    def initialize(profile_name:, attempts:)
      super(
        "retry limit exceeded for profile #{profile_name.inspect} after #{attempts} attempt(s)",
        profile_name: profile_name,
        attempts: attempts
      )
    end
  end

  # Raised when a circuit breaker is open and rejects the operation
  # without attempting it.
  class CircuitOpenError < ExecutionError
    attr_reader :opened_at

    def initialize(profile_name:, opened_at:)
      @opened_at = opened_at
      super(
        "circuit breaker for profile #{profile_name.inspect} is open (opened at #{opened_at})",
        profile_name: profile_name,
        attempts: 0
      )
    end
  end

  # ----- Instrumentation errors -----

  # Raised when a user-supplied instrumentation sink itself raises an
  # exception while emitting an event. Wraps the original error as #cause.
  #
  # The Runner catches and re-raises sink errors through this class so
  # that broken instrumentation never masquerades as an operational
  # failure of the wrapped block.
  class InstrumentationError < Error
    attr_reader :event_name

    def initialize(event_name:, original:)
      @event_name = event_name
      super("instrumentation sink raised while emitting #{event_name.inspect}: #{original.class}: #{original.message}")
    end
  end
end
