# frozen_string_literal: true

require_relative "strategy"

module Tenax
  module Retry
    module Backoff
      # Exponential backoff: delay = base * 2**(attempt - 1), capped.
      class Exponential < Strategy
        def initialize(*)
          # TODO: implement in Step 9
          super()
        end
      end
    end
  end
end