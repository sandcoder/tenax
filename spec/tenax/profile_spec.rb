# frozen_string_literal: true

RSpec.describe Tenax::Profile do
  let(:profile) { described_class.new(:test) }

  describe "#max_attempts" do
    it "defaults to 3" do
      expect(profile.max_attempts).to eq(3)
    end

    it "sets and returns self for chaining" do
      result = profile.max_attempts(5)
      expect(result).to eq(profile)
      expect(profile.max_attempts).to eq(5)
    end

    it "raises InvalidOptionError on zero" do
      expect { profile.max_attempts(0) }
        .to raise_error(Tenax::InvalidOptionError, /must be a positive Integer/)
    end

    it "raises InvalidOptionError on negative" do
      expect { profile.max_attempts(-1) }
        .to raise_error(Tenax::InvalidOptionError)
    end

    it "raises InvalidOptionError on non-Integer" do
      expect { profile.max_attempts("3") }
        .to raise_error(Tenax::InvalidOptionError)
    end
  end

  describe "#backoff" do
    it "defaults to an Exponential strategy" do
      expect(profile.backoff).to be_a(Tenax::Retry::Backoff::Exponential)
    end

    it "accepts a symbol with kwargs" do
      profile.backoff(:constant, interval: 0.5)
      expect(profile.backoff).to be_a(Tenax::Retry::Backoff::Constant)
      expect(profile.backoff.delay_for(1)).to eq(0.5)
    end

    it "accepts an instance directly" do
      strategy = Tenax::Retry::Backoff::Linear.new(base: 0.1)
      profile.backoff(strategy)
      expect(profile.backoff).to equal(strategy)
    end

    it "accepts duck-typed objects responding to #delay_for" do
      custom = Class.new do
        def delay_for(_attempt, **) = 0.42
      end.new

      profile.backoff(custom)
      expect(profile.backoff.delay_for(1)).to eq(0.42)
    end

    it "raises InvalidOptionError on unknown symbol" do
      expect { profile.backoff(:nonsense) }
        .to raise_error(Tenax::InvalidOptionError) { |error|
          expect(error.option).to eq(:backoff)
          expect(error.value).to eq(:nonsense)
        }
    end

    it "raises InvalidOptionError on object without #delay_for" do
      expect { profile.backoff("not a strategy") }
        .to raise_error(Tenax::InvalidOptionError) { |error|
          expect(error.option).to eq(:backoff)
          expect(error.value).to eq("not a strategy")
        }
    end

    %i[constant linear exponential decorrelated_jitter].each do |sym|
      it "supports the :#{sym} symbol" do
        case sym
        when :constant
          profile.backoff(sym, interval: 0.1)
        else
          profile.backoff(sym, base: 0.1, cap: 5.0)
        end
        expect(profile.backoff).to be_a(Tenax::Retry::Backoff.const_get(sym.to_s.split("_").map(&:capitalize).join))
      end
    end
  end

  describe "#retry_on" do
    it "defaults to [StandardError]" do
      expect(profile.retry_on).to eq([StandardError])
    end

    it "sets the list of retryable error classes" do
      profile.retry_on(IOError, ArgumentError)
      expect(profile.retry_on).to eq([IOError, ArgumentError])
    end

    it "raises InvalidOptionError on non-Exception classes" do
      expect { profile.retry_on(String) }
        .to raise_error(Tenax::InvalidOptionError) { |error|
          expect(error.option).to eq(:retry_on)
          expect(error.value).to eq([String])
        }
    end
  end

  describe "#finalize!" do
    it "freezes the profile" do
      profile.finalize!
      expect(profile).to be_frozen
    end
  end
end
