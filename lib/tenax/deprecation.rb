# frozen_string_literal: true

module Tenax
  # Emits deprecation warnings for soft-deprecated API surfaces.
  #
  # Usage:
  #
  #   Tenax::Deprecation.warn(
  #     "Tenax::Profile#legacy_setting is deprecated",
  #     instead: "Tenax::Profile#new_setting",
  #     removed_in: "1.0"
  #   )
  #
  # Each unique warning fires once per process by default to avoid
  # log spam. Set TENAX_DEPRECATION_BEHAVIOR to control:
  #
  #   "warn"    (default) - Kernel#warn once per call site
  #   "silence" - suppress warnings entirely
  #   "raise"   - raise on any deprecation use (for testing)
  #
  # @api private
  module Deprecation
    @seen = {}
    @mutex = Mutex.new

    class << self
      # Emit a deprecation warning if not already emitted for this call site.
      #
      # @param message [String] the deprecation message
      # @param instead [String, nil] the replacement API
      # @param removed_in [String, nil] the version where this will be removed
      def warn(message, instead: nil, removed_in: nil)
        return if behavior == :silence

        full_message = build_message(message, instead, removed_in)
        location = caller_locations(1, 1).first

        case behavior
        when :raise
          raise DeprecationError, full_message
        when :warn
          warn_once(full_message, location)
        end
      end

      # Reset the seen-warnings cache. Used in tests.
      def reset!
        @mutex.synchronize { @seen = {} }
      end

      private

      def behavior
        case ENV.fetch("TENAX_DEPRECATION_BEHAVIOR", nil)
        when "silence" then :silence
        when "raise"   then :raise
        else                :warn
        end
      end

      def build_message(message, instead, removed_in)
        parts = ["[DEPRECATION] #{message}"]
        parts << " Use #{instead} instead." if instead
        parts << " Will be removed in #{removed_in}." if removed_in
        parts.join
      end

      def warn_once(message, location)
        key = "#{location.path}:#{location.lineno}"
        @mutex.synchronize do
          return if @seen.key?(key)

          @seen[key] = true
          Kernel.warn("#{message} (called from #{key})")
        end
      end
    end

    # Raised when TENAX_DEPRECATION_BEHAVIOR=raise and a deprecated API is used.
    class DeprecationError < StandardError; end
  end
end
