# frozen_string_literal: true

RSpec.describe Tenax::Configuration do
  describe "#profile" do
    it "creates a new profile when given a block" do
      config = described_class.new
      profile = config.profile(:stripe) { |p| p.max_attempts 5 }

      expect(profile).to be_a(Tenax::Profile)
      expect(profile.name).to eq(:stripe)
      expect(profile.max_attempts).to eq(5)
    end

    it "fetches an existing profile when called without a block" do
      config = described_class.new
      config.profile(:stripe) { |p| p.max_attempts 5 }

      fetched = config.profile(:stripe)
      expect(fetched.max_attempts).to eq(5)
    end

    it "raises UnknownProfileError when fetching an unknown profile" do
      config = described_class.new
      expect { config.profile(:nope) }
        .to raise_error(Tenax::UnknownProfileError) { |e|
          expect(e.profile_name).to eq(:nope)
          expect(e.known_profiles).to eq([])
        }
    end

    it "raises InvalidOptionError when name is not a Symbol" do
      config = described_class.new
      expect { config.profile("stripe") { nil } }
        .to raise_error(Tenax::InvalidOptionError, /must be a Symbol/)
    end

    it "raises ConfigurationError when reconfiguring after finalize" do
      config = described_class.new
      config.profile(:stripe) { |p| p.max_attempts 3 }
      config.finalize!

      expect { config.profile(:new) { |p| p.max_attempts 1 } }
        .to raise_error(Tenax::ConfigurationError, /frozen/)
    end
  end

  describe "#finalize!" do
    it "freezes the configuration and all profiles" do
      config = described_class.new
      profile = config.profile(:stripe) { |p| p.max_attempts 3 }
      config.finalize!

      expect(config).to be_frozen
      expect(profile).to be_frozen
    end
  end

  describe "#profile_names" do
    it "returns the list of registered profile names" do
      config = described_class.new
      config.profile(:stripe) { |p| p.max_attempts 3 }
      config.profile(:s3) { |p| p.max_attempts 2 }
      expect(config.profile_names).to contain_exactly(:stripe, :s3)
    end
  end
end
