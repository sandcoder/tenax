# frozen_string_literal: true

RSpec.describe Tenax::Runner do
  let(:profile) do
    Tenax::Profile.new(:test).tap do |p|
      p.max_attempts(3)
      p.backoff(:constant, interval: 0.0)   # no real sleep needed
      p.retry_on(StandardError)
    end
  end

  let(:sleeper) { ->(_seconds) { } }   # records nothing, returns nothing
  let(:sink)    { RecordingSink.new }
  let(:runner)  { described_class.new(profile, instrumentation: sink, sleeper: sleeper) }

  # A test double for instrumentation that records all events.
  class RecordingSink
    attr_reader :events
    def initialize; @events = []; end
    def emit(event, payload = {}); @events << [event, payload]; end
  end

  describe "#call" do
    context "when the block succeeds on the first try" do
      it "returns a successful Result" do
        result = runner.call { 42 }
        expect(result).to be_success
        expect(result.value).to eq(42)
        expect(result.attempts).to eq(1)
      end

      it "emits run_started, attempt_started, attempt_succeeded, run_succeeded" do
        runner.call { 42 }
        expect(sink.events.map(&:first)).to eq(
          [:run_started, :attempt_started, :attempt_succeeded, :run_succeeded]
        )
      end
    end

    context "when the block succeeds on a later attempt" do
      it "retries until success" do
        attempts = 0
        result = runner.call do
          attempts += 1
          raise "transient" if attempts < 3
          :ok
        end

        expect(result).to be_success
        expect(result.value).to eq(:ok)
        expect(result.attempts).to eq(3)
      end

      it "emits retry_scheduled between attempts" do
        attempts = 0
        runner.call do
          attempts += 1
          raise "fail" if attempts < 2
          :ok
        end

        events = sink.events.map(&:first)
        expect(events).to include(:retry_scheduled)
      end
    end

    context "when the block always fails with a retryable error" do
      it "returns a failure Result after exhausting attempts" do
        result = runner.call { raise "always fails" }
        expect(result).to be_failure
        expect(result.attempts).to eq(3)
        expect(result.error).to be_a(StandardError)
        expect(result.error.message).to eq("always fails")
      end

      it "emits run_failed with reason :exhausted" do
        runner.call { raise "always fails" }
        run_failed = sink.events.find { |(e, _)| e == :run_failed }
        expect(run_failed[1][:reason]).to eq(:exhausted)
      end
    end

    context "when the block raises a non-retryable error" do
      let(:profile) do
        Tenax::Profile.new(:test).tap do |p|
          p.max_attempts(3)
          p.backoff(:constant, interval: 0.0)
          p.retry_on(IOError)   # only IOError is retryable
        end
      end

      it "fails immediately without retrying" do
        result = runner.call { raise ArgumentError, "bad" }
        expect(result).to be_failure
        expect(result.attempts).to eq(1)
        expect(result.error).to be_a(ArgumentError)
      end

      it "emits run_failed with reason :non_retryable" do
        runner.call { raise ArgumentError, "bad" }
        run_failed = sink.events.find { |(e, _)| e == :run_failed }
        expect(run_failed[1][:reason]).to eq(:non_retryable)
      end
    end

    context "with a real sleep verification" do
      let(:slept) { [] }
      let(:sleeper) { ->(seconds) { slept << seconds } }
      let(:profile) do
        Tenax::Profile.new(:test).tap do |p|
          p.max_attempts(3)
          p.backoff(:constant, interval: 0.5)
          p.retry_on(StandardError)
        end
      end

      it "calls the sleeper with the backoff delay between attempts" do
        runner.call { raise "fail" }
        expect(slept).to eq([0.5, 0.5])  # two sleeps for three attempts
      end
    end

    context "with a buggy instrumentation sink" do
      let(:sink) { broken_sink }
      let(:broken_sink) do
        Class.new do
          def emit(_event, _payload = {})
            raise "sink is broken"
          end
        end.new
      end

      it "does not let the sink crash the runner" do
        expect { runner.call { 42 } }.not_to raise_error
      end

      it "still returns the correct Result" do
        result = runner.call { 42 }
        expect(result).to be_success
        expect(result.value).to eq(42)
      end
    end

    it "raises ArgumentError when called without a block" do
      expect { runner.call }.to raise_error(ArgumentError, /requires a block/)
    end
  end
end