# frozen_string_literal: true

require_relative "strategy"

module Tenax
  module Retry
    module Backoff
      # Exponential backoff without jitter.
      #
      # delay = min(cap, base * factor ** (attempt - 1))
      #
      # Note: pure exponential backoff (no jitter) is generally NOT
      # recommended for production use against shared remote services,
      # because all clients retry at synchronized intervals after a
      # shared failure — producing a "thundering herd" load pattern.
      # Prefer DecorrelatedJitter unless you specifically need
      # deterministic delays.
      #
      # @example
      #   backoff = Tenax::Retry::Backoff::Exponential.new(base: 0.5, cap: 30)
      #   backoff.delay_for(1) # => 0.5
      #   backoff.delay_for(2) # => 1.0
      #   backoff.delay_for(3) # => 2.0
      #   backoff.delay_for(7) # => 30.0   (capped)
      class Exponential < Strategy
        DEFAULT_FACTOR = 2.0
        private_constant :DEFAULT_FACTOR

        # @param base [Numeric] initial delay in seconds; positive
        # @param cap [Numeric] maximum delay in seconds; positive
        # @param factor [Numeric] growth multiplier per attempt (default 2.0)
        # @raise [ArgumentError] on invalid configuration
        def initialize(base:, cap:, factor: DEFAULT_FACTOR)
          raise ArgumentError, "base must be positive, got #{base}"     if base <= 0
          raise ArgumentError, "cap must be positive, got #{cap}"       if cap <= 0
          raise ArgumentError, "factor must be > 1, got #{factor}"      if factor <= 1
          raise ArgumentError, "cap must be >= base, got base=#{base}, cap=#{cap}" if cap < base

          super()
          @base   = base.to_f
          @cap    = cap.to_f
          @factor = factor.to_f
          freeze
        end

        # @param attempt [Integer] 1-based attempt number
        # @return [Float] delay seconds (capped)
        def delay_for(attempt)
          raise ArgumentError, "attempt must be >= 1, got #{attempt}" if attempt < 1

          delay = @base * (@factor**(attempt - 1))
          [delay, @cap].min
        end
      end
    end
  end
end
