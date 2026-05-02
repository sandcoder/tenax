# frozen_string_literal: true

module Tenax
  # The execution engine. Coordinates retry policy, circuit breaker, and
  # instrumentation around the user's block.
  class Runner
    def initialize(profile)
      @profile = profile
      # TODO: implement orchestration in later step
    end

    def call(&block)
      # TODO: real orchestration. For now, just run the block once
      # and wrap the outcome.
      Result.new
    end
  end
end