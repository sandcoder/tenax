# frozen_string_literal: true

RSpec.describe Tenax do
  it "has a version number" do
    expect(Tenax::VERSION).not_to be_nil
  end

  describe ".configure / .run" do
    it "round-trips a successful run" do
      Tenax.configure do |c|
        c.profile :test do |p|
          p.max_attempts 3
          p.backoff :constant, interval: 0.0
          p.retry_on StandardError
        end
      end

      result = Tenax.run(:test) { :ok }
      expect(result).to be_success
      expect(result.value).to eq(:ok)
    end

    it "freezes configuration on first run" do
      Tenax.configure do |c|
        c.profile :test do |p|
          p.max_attempts 3
          p.backoff :constant, interval: 0.0
        end
      end

      Tenax.run(:test) { :ok } rescue nil
      expect(Tenax.configuration).to be_frozen
    end

    it "raises UnknownProfileError on unknown profile" do
      Tenax.configure { |c| c.profile(:test) { |p| p.max_attempts 1 } }
      expect { Tenax.run(:nope) { } }
        .to raise_error(Tenax::UnknownProfileError)
    end
  end
end