# frozen_string_literal: true

require_relative "strategy"

module Tenax
  module Retry
    module Backoff
      # Linear backoff: delay = base * attempt.
      class Linear < Strategy
        def initialize(*)
          # TODO: implement in Step 9
          super()
        end
      end
    end
  end
end