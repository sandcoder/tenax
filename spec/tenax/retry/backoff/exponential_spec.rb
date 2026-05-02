# frozen_string_literal: true

RSpec.describe Tenax::Retry::Backoff::Exponential do
  describe "#initialize" do
    it "raises if base is non-positive" do
      expect { described_class.new(base: 0, cap: 5) }
        .to raise_error(ArgumentError, /base must be positive/)
      expect { described_class.new(base: -1, cap: 5) }
        .to raise_error(ArgumentError, /base must be positive/)
    end

    it "raises if cap is non-positive" do
      expect { described_class.new(base: 1, cap: 0) }
        .to raise_error(ArgumentError, /cap must be positive/)
    end

    it "raises if factor <= 1" do
      expect { described_class.new(base: 1, cap: 5, factor: 1) }
        .to raise_error(ArgumentError, /factor must be > 1/)
    end

    it "raises if cap < base" do
      expect { described_class.new(base: 5, cap: 1) }
        .to raise_error(ArgumentError, /cap must be >= base/)
    end
  end

  describe "#delay_for" do
    let(:backoff) { described_class.new(base: 0.1, cap: 5.0, factor: 2.0) }

    it "returns base on first attempt" do
      expect(backoff.delay_for(1)).to eq(0.1)
    end

    it "doubles each attempt" do
      expect(backoff.delay_for(2)).to be_within(0.0001).of(0.2)
      expect(backoff.delay_for(3)).to be_within(0.0001).of(0.4)
      expect(backoff.delay_for(4)).to be_within(0.0001).of(0.8)
    end

    it "caps the delay at the configured cap" do
      expect(backoff.delay_for(20)).to eq(5.0)
    end

    it "raises ArgumentError on attempt < 1" do
      expect { backoff.delay_for(0) }
        .to raise_error(ArgumentError, /attempt must be >= 1/)
    end
  end
end
