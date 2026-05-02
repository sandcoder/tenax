# frozen_string_literal: true

RSpec.describe Tenax::Retry::Backoff::DecorrelatedJitter do
  describe "#initialize" do
    it "raises if base is non-positive" do
      expect { described_class.new(base: 0, cap: 5) }
        .to raise_error(ArgumentError, /base must be positive/)
    end

    it "raises if cap < base" do
      expect { described_class.new(base: 5, cap: 1) }
        .to raise_error(ArgumentError, /cap must be >= base/)
    end
  end

  describe "#delay_for" do
    let(:backoff) { described_class.new(base: 0.2, cap: 10.0, random: Random.new(42)) }

    it "returns a delay in [base, base*3] on the first attempt" do
      delay = backoff.delay_for(1)
      expect(delay).to be >= 0.2
      expect(delay).to be < 0.6
    end

    it "uses previous_delay to compute the upper bound" do
      delay = backoff.delay_for(2, previous_delay: 1.0)
      expect(delay).to be >= 0.2
      expect(delay).to be < 3.0
    end

    it "respects the cap" do
      delay = backoff.delay_for(5, previous_delay: 100.0)
      expect(delay).to be <= 10.0
    end

    it "is deterministic with a seeded Random" do
      a = described_class.new(base: 0.2, cap: 10.0, random: Random.new(42))
      b = described_class.new(base: 0.2, cap: 10.0, random: Random.new(42))
      expect(a.delay_for(1)).to eq(b.delay_for(1))
    end

    it "raises on attempt < 1" do
      expect { backoff.delay_for(0) }
        .to raise_error(ArgumentError, /attempt must be >= 1/)
    end
  end
end
