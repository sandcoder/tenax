# frozen_string_literal: true

RSpec.describe Tenax::Retry::Backoff::Linear do
  describe "#initialize" do
    it "raises on negative base" do
      expect { described_class.new(base: -1) }
        .to raise_error(ArgumentError, /base must be non-negative/)
    end

    it "raises on negative cap" do
      expect { described_class.new(base: 1, cap: -1) }
        .to raise_error(ArgumentError, /cap must be non-negative/)
    end

    it "accepts nil cap (uncapped)" do
      expect { described_class.new(base: 1) }.not_to raise_error
    end
  end

  describe "#delay_for" do
    context "without cap" do
      let(:backoff) { described_class.new(base: 0.5) }

      it "scales linearly with attempt" do
        expect(backoff.delay_for(1)).to eq(0.5)
        expect(backoff.delay_for(2)).to eq(1.0)
        expect(backoff.delay_for(10)).to eq(5.0)
      end
    end

    context "with cap" do
      let(:backoff) { described_class.new(base: 0.5, cap: 2.0) }

      it "scales linearly until the cap is reached" do
        expect(backoff.delay_for(1)).to eq(0.5)
        expect(backoff.delay_for(3)).to eq(1.5)
        expect(backoff.delay_for(4)).to eq(2.0)
      end

      it "returns the cap once exceeded" do
        expect(backoff.delay_for(100)).to eq(2.0)
      end
    end
  end
end
