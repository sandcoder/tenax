# frozen_string_literal: true

RSpec.describe Tenax::Result do
  describe ".success" do
    let(:result) do
      described_class.success(value: 42, profile_name: :test, attempts: 1, duration_ms: 5.0)
    end

    it "is a success" do
      expect(result).to be_success
      expect(result).not_to be_failure
    end

    it "carries the value" do
      expect(result.value).to eq(42)
      expect(result.value!).to eq(42)
    end

    it "has nil error" do
      expect(result.error).to be_nil
    end

    it "is frozen" do
      expect(result).to be_frozen
    end
  end

  describe ".failure" do
    let(:error) { StandardError.new("boom") }
    let(:result) do
      described_class.failure(error: error, profile_name: :test, attempts: 3, duration_ms: 100.0)
    end

    it "is a failure" do
      expect(result).to be_failure
      expect(result).not_to be_success
    end

    it "carries the error and nil value" do
      expect(result.error).to equal(error)
      expect(result.value).to be_nil
    end

    it "raises the error on #value!" do
      expect { result.value! }.to raise_error(StandardError, "boom")
    end
  end

  describe "#on_success / #on_failure" do
    it "yields to on_success only when successful" do
      success = described_class.success(value: 1, profile_name: :t, attempts: 1, duration_ms: 0.0)
      success_called = false
      failure_called = false

      success.on_success { success_called = true }.on_failure { failure_called = true }

      expect(success_called).to be true
      expect(failure_called).to be false
    end

    it "yields to on_failure only when failed" do
      failure = described_class.failure(error: StandardError.new, profile_name: :t,
                                        attempts: 1, duration_ms: 0.0)
      success_called = false
      failure_called = false

      failure.on_success { success_called = true }.on_failure { failure_called = true }

      expect(success_called).to be false
      expect(failure_called).to be true
    end

    it "returns self for chaining" do
      r = described_class.success(value: 1, profile_name: :t, attempts: 1, duration_ms: 0.0)
      expect(r.on_success { nil }).to equal(r)
      expect(r.on_failure { nil }).to equal(r)
    end
  end

  describe "pattern matching" do
    it "deconstructs to a hash with documented keys" do
      result = described_class.success(value: 99, profile_name: :test, attempts: 2, duration_ms: 10.0)
      case result
      in { success: true, value: v, attempts: a }
        expect(v).to eq(99)
        expect(a).to eq(2)
      else
        raise "pattern did not match"
      end
    end
  end
end
