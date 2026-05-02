# frozen_string_literal: true

require_relative "strategy"

module Tenax
  module Retry
    module Backoff
      # Decorrelated jitter backoff (AWS-style).
      #
      # delay = min(cap, random(base, previous_delay * 3))
      # On the first attempt (no previous_delay), delay = random(base, base * 3).
      #
      # This is the recommended backoff for production retry against
      # shared remote services. It avoids both the synchronization
      # problem of plain exponential backoff and the "stuck low" problem
      # of full jitter.
      #
      # See: https://aws.amazon.com/blogs/architecture/exponential-backoff-and-jitter/
      #
      # @example
      #   backoff = Tenax::Retry::Backoff::DecorrelatedJitter.new(base: 0.2, cap: 10)
      #   d1 = backoff.delay_for(1)                              # => random(0.2, 0.6)
      #   d2 = backoff.delay_for(2, previous_delay: d1)          # => random(0.2, d1 * 3)
      #   d3 = backoff.delay_for(3, previous_delay: d2)          # => random(0.2, d2 * 3)
      class DecorrelatedJitter < Strategy
        # @param base [Numeric] minimum/seed delay in seconds; positive
        # @param cap [Numeric] maximum delay in seconds; >= base
        # @param random [#rand] random source (injectable for testing)
        # @raise [ArgumentError] on invalid configuration
        def initialize(base:, cap:, random: Random.new)
          raise ArgumentError, "base must be positive, got #{base}" if base <= 0
          raise ArgumentError, "cap must be >= base, got base=#{base}, cap=#{cap}" if cap < base

          super()
          @base   = base.to_f
          @cap    = cap.to_f
          @random = random
          freeze
        end

        # @param attempt [Integer] 1-based attempt number
        # @param previous_delay [Float, nil] delay used before the previous attempt
        # @return [Float] delay seconds in [base, cap]
        def delay_for(attempt, previous_delay: nil)
          raise ArgumentError, "attempt must be >= 1, got #{attempt}" if attempt < 1

          # On the first retry, seed with `base` so the formula has a starting point.
          prev = previous_delay || @base
          upper = [prev * 3, @cap].min

          # If upper has fallen to base (or below — shouldn't happen but be defensive),
          # we just return base; no random range to draw from.
          return @base if upper <= @base

          @base + (@random.rand * (upper - @base))
        end
      end
    end
  end
end
