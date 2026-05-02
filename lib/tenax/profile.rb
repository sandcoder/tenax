# frozen_string_literal: true

require_relative "errors"
require_relative "retry/backoff/strategy"
require_relative "retry/backoff/constant"
require_relative "retry/backoff/linear"
require_relative "retry/backoff/exponential"
require_relative "retry/backoff/decorrelated_jitter"

module Tenax
  # Per-profile configuration. Created via Configuration#profile.
  #
  # Profiles are configured via a DSL block; methods serve double duty
  # as setters (when called with arguments) and readers (when called
  # without). This is the standard Ruby DSL convention.
  #
  #   Tenax.configure do |c|
  #     c.profile :stripe do |p|
  #       p.max_attempts 5                          # set
  #       p.backoff :exponential, base: 0.2, cap: 5
  #       p.retry_on Net::ReadTimeout, IOError
  #     end
  #   end
  #
  #   Tenax.configuration.profile(:stripe).max_attempts # => 5 (read)
  #
  # Once the configure block exits, the profile is frozen.
  class Profile
    DEFAULT_MAX_ATTEMPTS = 3
    private_constant :DEFAULT_MAX_ATTEMPTS

    BACKOFF_REGISTRY = {
      constant:            Retry::Backoff::Constant,
      linear:              Retry::Backoff::Linear,
      exponential:         Retry::Backoff::Exponential,
      decorrelated_jitter: Retry::Backoff::DecorrelatedJitter
    }.freeze
    private_constant :BACKOFF_REGISTRY

    UNSET = Object.new.tap { |o| o.define_singleton_method(:inspect) { "UNSET" } }.freeze
    private_constant :UNSET

    attr_reader :name

    def initialize(name)
      @name = name
      @max_attempts = DEFAULT_MAX_ATTEMPTS
      @backoff = Retry::Backoff::Exponential.new(base: 0.5, cap: 30.0)
      @retry_on_errors = [StandardError].freeze
    end

    # Get or set the maximum number of attempts.
    # @param value [Integer, UNSET] when provided, sets the value
    # @return [Integer, self] current value when reading, self when writing
    def max_attempts(value = UNSET)
      return @max_attempts if value.equal?(UNSET)

      validate_max_attempts!(value)
      @max_attempts = value
      self
    end

    # Get or set the backoff strategy.
    # When called with no arguments, returns the current strategy.
    # When called with arguments, sets it. Accepts a symbol referencing
    # a built-in strategy or any object responding to #delay_for.
    #
    # @example symbol form
    #   p.backoff :exponential, base: 0.2, cap: 5.0
    # @example instance form
    #   p.backoff MyCustomBackoff.new
    # @example reading
    #   p.backoff   # => current strategy instance
    def backoff(strategy_or_symbol = UNSET, **options)
      return @backoff if strategy_or_symbol.equal?(UNSET)

      @backoff = build_backoff(strategy_or_symbol, **options)
      self
    end

    # Get or set the list of retryable error classes.
    # When called with no arguments, returns the current list.
    # When called with arguments, replaces the list.
    #
    # @example
    #   p.retry_on Net::ReadTimeout, Net::OpenTimeout, IOError
    def retry_on(*error_classes)
      return @retry_on_errors if error_classes.empty? && instance_variable_defined?(:@retry_on_errors)

      validate_retry_on!(error_classes)
      @retry_on_errors = error_classes.freeze
      self
    end

    # Freeze the profile, preventing further mutation.
    # @api private
    def finalize!
      freeze
    end

    private

    def validate_max_attempts!(value)
      return if value.is_a?(Integer) && value >= 1

      raise InvalidOptionError.new(
        profile_name: @name,
        option: :max_attempts,
        value: value,
        expected: "must be a positive Integer"
      )
    end

    def validate_retry_on!(error_classes)
      bad = error_classes.reject { |c| c.is_a?(Class) && c <= Exception }
      return if bad.empty?

      raise InvalidOptionError.new(
        profile_name: @name,
        option: :retry_on,
        value: bad,
        expected: "arguments must be Exception subclasses"
      )
    end

    def build_backoff(strategy_or_symbol, **options)
      case strategy_or_symbol
      when Symbol
        klass = BACKOFF_REGISTRY[strategy_or_symbol]
        unless klass
          raise InvalidOptionError.new(
            profile_name: @name,
            option: :backoff,
            value: strategy_or_symbol,
            expected: "must be one of #{BACKOFF_REGISTRY.keys.inspect} or an object responding to #delay_for"
          )
        end
        klass.new(**options)
      else
        unless strategy_or_symbol.respond_to?(:delay_for)
          raise InvalidOptionError.new(
            profile_name: @name,
            option: :backoff,
            value: strategy_or_symbol,
            expected: "must respond to #delay_for"
          )
        end
        strategy_or_symbol
      end
    end
  end
end