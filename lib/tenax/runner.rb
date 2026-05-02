# frozen_string_literal: true

require_relative "errors"
require_relative "result"

module Tenax
  # Executes a block under a profile's resilience policy.
  #
  # The Runner owns the retry loop, dispatches to the configured backoff
  # strategy between attempts, classifies errors as retryable or terminal,
  # and emits instrumentation events at each phase.
  #
  # Users typically don't construct a Runner directly; Tenax.run does it.
  #
  # @api private
  class Runner
    def initialize(profile, instrumentation: nil, sleeper: Kernel.method(:sleep), clock: Process.method(:clock_gettime))
      @profile = profile
      @instrumentation = instrumentation || Tenax.configuration.instrumentation
      @sleeper = sleeper
      @clock = clock
    end

    # Execute the block.
    # @yield the operation to execute
    # @return [Tenax::Result]
    def call(&block)
      raise ArgumentError, "Tenax::Runner#call requires a block" unless block

      start_time = monotonic_now
      attempts = 0
      previous_delay = nil
      last_error = nil

      emit(:run_started, profile_name: @profile.name)

      while attempts < @profile.max_attempts
        attempts += 1
        emit(:attempt_started, profile_name: @profile.name, attempt: attempts)
        result, previous_delay, last_error =
          execute_attempt(block, attempts, start_time, previous_delay)
        return result if result
        break if last_error && attempts >= @profile.max_attempts
      end

      exhausted_result(last_error, attempts, start_time)
    end

    private

    def execute_attempt(block, attempts, start_time, previous_delay)
      value = block.call
      [success_result(value, attempts, start_time), previous_delay, nil]
    rescue StandardError => e
      emit(:attempt_failed, profile_name: @profile.name, attempt: attempts, error: e)
      return [non_retryable_result(e, attempts, start_time), previous_delay, e] unless retryable?(e)
      return [nil, previous_delay, e] if attempts >= @profile.max_attempts

      new_delay = schedule_retry(attempts, previous_delay)
      [nil, new_delay, e]
    end

    def success_result(value, attempts, start_time)
      duration_ms = elapsed_ms(start_time)
      emit(:attempt_succeeded, profile_name: @profile.name, attempt: attempts, duration_ms: duration_ms)
      emit(:run_succeeded, profile_name: @profile.name, attempts: attempts, duration_ms: duration_ms)
      Result.success(value: value, profile_name: @profile.name, attempts: attempts, duration_ms: duration_ms)
    end

    def non_retryable_result(error, attempts, start_time)
      duration_ms = elapsed_ms(start_time)
      emit(:run_failed, profile_name: @profile.name, attempts: attempts,
                        duration_ms: duration_ms, error: error, reason: :non_retryable)
      Result.failure(error: error, profile_name: @profile.name, attempts: attempts, duration_ms: duration_ms)
    end

    def exhausted_result(last_error, attempts, start_time)
      duration_ms = elapsed_ms(start_time)
      emit(:run_failed, profile_name: @profile.name, attempts: attempts,
                        duration_ms: duration_ms, error: last_error, reason: :exhausted)
      Result.failure(error: last_error, profile_name: @profile.name, attempts: attempts, duration_ms: duration_ms)
    end

    def schedule_retry(attempts, previous_delay)
      delay = @profile.backoff.delay_for(attempts, previous_delay: previous_delay)
      emit(:retry_scheduled, profile_name: @profile.name, next_attempt: attempts + 1, delay_seconds: delay)
      sleep_for(delay)
      delay
    end

    def retryable?(error)
      @profile.retry_on.any? { |klass| error.is_a?(klass) }
    end

    def sleep_for(seconds)
      @sleeper.call(seconds)
    end

    def monotonic_now
      @clock.call(Process::CLOCK_MONOTONIC)
    end

    def elapsed_ms(start_time)
      ((monotonic_now - start_time) * 1000.0).round(3)
    end

    def emit(event, payload = {})
      @instrumentation.emit(event, payload)
    rescue StandardError => e
      # Instrumentation failures must NEVER crash the runner. Swallow
      # and re-emit (best-effort) as an instrumentation_error event.
      # If THAT also fails, give up silently.
      begin
        @instrumentation.emit(:instrumentation_error,
                              event: event, error: e, profile_name: @profile.name)
      rescue StandardError
        # really give up
      end
    end
  end
end
