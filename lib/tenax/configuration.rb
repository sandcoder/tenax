# frozen_string_literal: true

require_relative "errors"
require_relative "instrumentation"
require_relative "profile"

module Tenax
  # Top-level configuration object. Holds named profiles and global
  # settings. Accessed via Tenax.configure or Tenax.configuration.
  #
  # @example
  #   Tenax.configure do |c|
  #     c.instrumentation = MyStatsdSink.new
  #     c.profile :stripe do |p|
  #       p.max_attempts 5
  #       p.backoff :exponential, base: 0.2, cap: 5.0
  #     end
  #   end
  class Configuration
    attr_accessor :instrumentation

    def initialize
      @profiles = {}
      @instrumentation = Instrumentation::Null.new
    end

    # Define a new profile or fetch an existing one.
    #
    # When called with a block, creates (or reopens) a profile and
    # yields it for configuration.
    # When called without a block, fetches an existing profile by name.
    #
    # @param name [Symbol] the profile name
    # @yieldparam profile [Tenax::Profile]
    # @return [Tenax::Profile]
    # @raise [ConfigurationError] if reading and the profile is unknown
    def profile(name, &block)
      unless name.is_a?(Symbol)
        raise InvalidOptionError.new(
          profile_name: nil,
          option: :name,
          value: name,
          expected: "must be a Symbol"
        )
      end

      if block
        raise ConfigurationError, "configuration is frozen; reset! before reconfiguring" if frozen?

        prof = (@profiles[name] ||= Profile.new(name))
        block.call(prof)
        prof
      else
        @profiles.fetch(name) do
          raise UnknownProfileError.new(name, @profiles.keys)
        end
      end
    end

    # @return [Array<Symbol>] names of all configured profiles
    def profile_names
      @profiles.keys
    end

    # Freeze the configuration and all profiles within it.
    # @api private
    def finalize!
      @profiles.each_value(&:finalize!)
      @profiles.freeze
      freeze
    end
  end
end
