# frozen_string_literal: true

module Tenax
  # The outcome of a Tenax.run invocation.
  #
  # A Result is either a success carrying the return value of the user's
  # block, or a failure carrying the exception that caused giveup. It
  # also carries metadata about the execution: the profile used, the
  # number of attempts made, and the elapsed wall-clock time.
  #
  # Results are immutable value objects. Use #success?, #failure?,
  # #value, #value!, #error, and the on_*/and_* helpers to work with
  # them.
  #
  # @example basic usage
  #   result = Tenax.run(:stripe) { call_api }
  #   if result.success?
  #     process(result.value)
  #   else
  #     log(result.error)
  #   end
  #
  # @example raise-on-failure style
  #   value = Tenax.run(:stripe) { call_api }.value!
  #
  # @example callbacks
  #   Tenax.run(:stripe) { call_api }
  #        .on_success { |v| process(v) }
  #        .on_failure { |e| log(e) }
  #
  # @example pattern matching (Ruby 3.0+)
  #   case Tenax.run(:stripe) { call_api }
  #   in { success: true, value: charge }
  #     ship_order(charge)
  #   in { success: false, error: }
  #     handle(error)
  #   end
  class Result < Data.define(:success, :value, :error, :profile_name, :attempts, :duration_ms)
    # Construct a successful result.
    # @param value [Object] the value returned by the user's block
    # @param profile_name [Symbol]
    # @param attempts [Integer]
    # @param duration_ms [Float]
    # @return [Result]
    def self.success(value:, profile_name:, attempts:, duration_ms:)
      new(success: true, value: value, error: nil,
          profile_name: profile_name, attempts: attempts, duration_ms: duration_ms)
    end

    # Construct a failed result.
    # @param error [Exception] the exception from the final attempt or rejection
    # @param profile_name [Symbol]
    # @param attempts [Integer]
    # @param duration_ms [Float]
    # @return [Result]
    def self.failure(error:, profile_name:, attempts:, duration_ms:)
      new(success: false, value: nil, error: error,
          profile_name: profile_name, attempts: attempts, duration_ms: duration_ms)
    end

    # @return [Boolean] true on success
    def success?
      success
    end

    # @return [Boolean] true on failure
    def failure?
      !success
    end

    # Return the value on success, or raise the underlying error on failure.
    # Use this when you want exception semantics from a Result.
    #
    # @return [Object] the success value
    # @raise [Exception] the underlying error on failure
    def value!
      raise error unless success?

      value
    end

    # Yield the value if the result is a success. Returns self for chaining.
    # @yieldparam value [Object]
    # @return [Result] self
    def on_success
      yield(value) if success? && block_given?
      self
    end

    # Yield the error if the result is a failure. Returns self for chaining.
    # @yieldparam error [Exception]
    # @return [Result] self
    def on_failure
      yield(error) if failure? && block_given?
      self
    end

    # Pattern-matching deconstruction support is provided automatically
    # by Data.define. The pattern keys are: :success, :value, :error,
    # :profile_name, :attempts, :duration_ms.
  end
end
