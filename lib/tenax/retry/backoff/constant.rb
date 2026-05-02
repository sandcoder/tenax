# frozen_string_literal: true

require_relative "strategy"

module Tenax
  module Retry
    module Backoff
      # Constant delay between retry attempts.
      #
      # Returns +interval+ seconds for every attempt, regardless of attempt
      # number. Useful for simple retry loops where load characteristics
      # don't justify exponential growth (e.g., retrying a quick local
      # operation a small number of times).
      #
      # @example
      #   backoff = Tenax::Retry::Backoff::Constant.new(0.5)
      #   backoff.delay_for(1) # => 0.5
      #   backoff.delay_for(7) # => 0.5
      class Constant < Strategy
        # @param interval [Numeric] seconds to wait between attempts
        # @raise [ArgumentError] if interval is negative
        def initialize(interval)
          raise ArgumentError, "interval must be non-negative, got #{interval}" if interval.negative?

          @interval = interval.to_f
          freeze
        end

        # @param _attempt [Integer] ignored
        # @return [Float] the configured interval
        def delay_for(_attempt)
          @interval
        end
      end
    end
  end
end