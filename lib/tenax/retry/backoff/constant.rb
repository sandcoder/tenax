# frozen_string_literal: true

require_relative "strategy"

module Tenax
  module Retry
    module Backoff
      # Constant delay between attempts. Simplest strategy.
      class Constant < Strategy
        def initialize(*)
          # TODO: implement in Step 9
          super()
        end
      end
    end
  end
end