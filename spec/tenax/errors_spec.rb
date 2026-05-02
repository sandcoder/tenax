# frozen_string_literal: true

RSpec.describe "Tenax error hierarchy" do # rubocop:disable RSpec/DescribeClass
  it "roots all errors at Tenax::Error" do
    [
      Tenax::ConfigurationError,
      Tenax::UnknownProfileError,
      Tenax::InvalidOptionError,
      Tenax::ExecutionError,
      Tenax::RetryLimitExceeded,
      Tenax::CircuitOpenError,
      Tenax::InstrumentationError
    ].each do |klass|
      expect(klass.ancestors).to include(Tenax::Error)
    end
  end

  it "roots Tenax::Error at StandardError, not Exception" do
    expect(Tenax::Error.ancestors).to include(StandardError)
    expect(Tenax::Error).to be < StandardError
  end

  describe Tenax::UnknownProfileError do
    let(:error) { described_class.new(:nope, %i[stripe s3]) }

    it "carries profile_name and known_profiles" do
      expect(error.profile_name).to eq(:nope)
      expect(error.known_profiles).to eq(%i[stripe s3])
    end

    it "produces a helpful message" do
      expect(error.message).to include(":nope")
      expect(error.message).to include(":stripe")
    end
  end

  describe Tenax::InvalidOptionError do
    it "formats with profile prefix when profile_name is given" do
      err = described_class.new(profile_name: :stripe, option: :max_attempts,
                                value: 0, expected: "must be positive")
      expect(err.message).to eq("profile :stripe: max_attempts must be positive, got 0")
    end

    it "formats without profile prefix when profile_name is nil" do
      err = described_class.new(option: :name, value: "x", expected: "must be Symbol")
      expect(err.message).to eq('name must be Symbol, got "x"')
    end
  end

  describe Tenax::RetryLimitExceeded do
    it "carries profile_name and attempts" do
      err = described_class.new(profile_name: :stripe, attempts: 5)
      expect(err.profile_name).to eq(:stripe)
      expect(err.attempts).to eq(5)
    end

    it "preserves cause when raised inside a rescue" do
      begin
        raise StandardError, "underlying"
      rescue StandardError
        raise described_class.new(profile_name: :s, attempts: 3)
      end
    rescue described_class => e
      expect(e.cause).to be_a(StandardError)
      expect(e.cause.message).to eq("underlying")
    end
  end
end
