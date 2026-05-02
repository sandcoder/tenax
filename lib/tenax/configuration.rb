# frozen_string_literal: true

require_relative "profile"

module Tenax
  # Top-level configuration. Holds named profiles and global settings.
  # Accessed via Tenax.configure.
  class Configuration
    def initialize
      @profiles = {}
      # TODO: implement in Step 10
    end

    # Define or fetch a profile.
    def profile(name, &block)
      raise ConfigurationError, "Unknown profile: #{name.inspect}" unless @profiles.key?(name) || block
      # TODO: full implementation in Step 10
      @profiles[name] ||= Profile.new(name)
    end
  end
end