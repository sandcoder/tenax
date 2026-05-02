# frozen_string_literal: true

module Tenax
  # Configuration for a single named profile (e.g., :stripe, :s3).
  # Created via Configuration#profile.
  class Profile
    attr_reader :name

    def initialize(name)
      @name = name
      # TODO: implement DSL in Step 10
    end
  end
end