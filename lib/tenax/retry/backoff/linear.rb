# frozen_string_literal: true

require_relative "strategy"

module Tenax
  module Retry
    module Backoff
      # Linear backoff: delay grows in proportion to attempt number.
      #
      # delay = base * attempt (capped at +cap+ if provided)
      #
      # Useful when you want some growth between attempts but not the
      # aggressive doubling of exponential backoff.
      #
      # @example
      #   backoff = Tenax::Retry::Backoff::Linear.new(base: 0.5, cap: 5.0)
      #   backoff.delay_for(1) # => 0.5
      #   backoff.delay_for(2) # => 1.0
      #   backoff.delay_for(3) # => 1.5
      #   backoff.delay_for(20) # => 5.0   (capped)
      class Linear < Strategy
        # @param base [Numeric] seconds; the unit increment per attempt
        # @param cap [Numeric, nil] maximum delay in seconds, or nil for uncapped
        # @raise [ArgumentError] if base is negative or cap is negative
        def initialize(base:, cap: nil)
          raise ArgumentError, "base must be non-negative, got #{base}" if base.negative?
          raise ArgumentError, "cap must be non-negative, got #{cap}" if cap&.negative?

          super()
          @base = base.to_f
          @cap  = cap&.to_f
          freeze
        end

        # @param attempt [Integer] 1-based attempt number
        # @return [Float] delay seconds
        def delay_for(attempt)
          delay = @base * attempt
          @cap ? [delay, @cap].min : delay
        end
      end
    end
  end
end
