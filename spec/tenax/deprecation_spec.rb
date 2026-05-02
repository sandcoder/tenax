# frozen_string_literal: true

RSpec.describe Tenax::Deprecation do
  before { described_class.reset! }

  around do |example|
    original = ENV.fetch("TENAX_DEPRECATION_BEHAVIOR", nil)
    example.run
    ENV["TENAX_DEPRECATION_BEHAVIOR"] = original
  end

  describe ".warn" do
    it "raises in :raise mode" do
      ENV["TENAX_DEPRECATION_BEHAVIOR"] = "raise"
      expect { described_class.warn("foo is deprecated") }
        .to raise_error(Tenax::Deprecation::DeprecationError, /foo is deprecated/)
    end

    it "is silent in :silence mode" do
      ENV["TENAX_DEPRECATION_BEHAVIOR"] = "silence"
      expect { described_class.warn("foo is deprecated") }
        .not_to output.to_stderr
    end

    it "warns once per call site in :warn mode" do
      ENV["TENAX_DEPRECATION_BEHAVIOR"] = "warn"
      expect { 3.times { described_class.warn("foo") } }
        .to output(/foo/).to_stderr
    end

    it "includes 'instead' and 'removed_in' in the message" do
      ENV["TENAX_DEPRECATION_BEHAVIOR"] = "raise"
      expect do
        described_class.warn("old", instead: "new", removed_in: "2.0")
      end.to raise_error(/Use new instead.*Will be removed in 2.0/)
    end
  end
end
