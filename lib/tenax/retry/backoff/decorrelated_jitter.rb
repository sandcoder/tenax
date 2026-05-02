# frozen_string_literal: true

require_relative "strategy"

module Tenax
  module Retry
    module Backoff
      # AWS-style decorrelated jitter. Reduces thundering-herd effects.
      # See: https://aws.amazon.com/blogs/architecture/exponential-backoff-and-jitter/
      class DecorrelatedJitter < Strategy
        def initialize(*)
          # TODO: implement in Step 9
          super()
        end
      end
    end
  end
end