# frozen_string_literal: true

module Tenax
  module Retry
    # Decides whether a given exception is retryable.
    # Pluggable: users can supply their own classifier.
    class Classifier
      def initialize(*)
        # TODO: implement in Step 8
      end

      def retryable?(_error)
        # TODO
        false
      end
    end
  end
end
