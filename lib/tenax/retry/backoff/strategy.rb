# frozen_string_literal: true

module Tenax
  module Retry
    module Backoff
      # Abstract base class for backoff strategies.
      #
      # Subclasses must implement #delay_for(attempt, previous_delay:).
      # The +previous_delay+ argument is optional context: stateless
      # strategies (Constant, Linear, Exponential) ignore it; stateful
      # strategies (DecorrelatedJitter) use it.
      #
      # Contract:
      # - +attempt+ is a 1-based integer (>= 1).
      # - +previous_delay+ is the Float delay returned by the previous
      #   call in this retry sequence, or nil for the first call.
      # - Return value is a Float number of seconds, never negative.
      # - Implementations must be thread-safe.
      class Strategy
        # @param attempt [Integer] 1-based attempt number that just failed
        # @param previous_delay [Float, nil] delay before previous attempt
        # @return [Float] non-negative seconds to wait before next attempt
        # @raise [NotImplementedError] subclasses must override
        def delay_for(attempt, previous_delay: nil)
          raise NotImplementedError, "#{self.class}#delay_for must be implemented"
        end
      end
    end
  end
end
