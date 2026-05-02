# frozen_string_literal: true

RSpec.describe Tenax::Retry::Backoff::Constant do
  describe "#initialize" do
    it "accepts a non-negative interval" do
      expect { described_class.new(interval: 0.0) }.not_to raise_error
      expect { described_class.new(interval: 0.5) }.not_to raise_error
    end

    it "raises ArgumentError on negative interval" do
      expect { described_class.new(interval: -0.1) }
        .to raise_error(ArgumentError, /must be non-negative/)
    end

    it "coerces Integer interval to Float" do
      backoff = described_class.new(interval: 2)
      expect(backoff.delay_for(1)).to eq(2.0)
    end

    it "produces a frozen instance" do
      backoff = described_class.new(interval: 0.5)
      expect(backoff).to be_frozen
    end
  end

  describe "#delay_for" do
    let(:backoff) { described_class.new(interval: 0.5) }

    it "returns the interval regardless of attempt number" do
      expect(backoff.delay_for(1)).to eq(0.5)
      expect(backoff.delay_for(7)).to eq(0.5)
      expect(backoff.delay_for(99_999)).to eq(0.5)
    end

    it "ignores the previous_delay kwarg" do
      expect(backoff.delay_for(1, previous_delay: 100.0)).to eq(0.5)
    end
  end
end
