# frozen_string_literal: true

module Tenax
  module Retry
    module Backoff
      # Abstract base for backoff strategies. Subclasses implement #delay_for.
      class Strategy
        # @param attempt [Integer] 1-based attempt number
        # @return [Float] seconds to wait before next attempt
        def delay_for(attempt)
          raise NotImplementedError, "Subclass must implement #delay_for"
        end
      end
    end
  end
end