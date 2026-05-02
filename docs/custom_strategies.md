# Custom Backoff Strategies

Tenax's backoff strategies are pluggable. Any object that responds to `#delay_for(attempt, previous_delay: nil)` can be used as a backoff.

## Subclassing the Strategy base

```ruby
class FibonacciBackoff < Tenax::Retry::Backoff::Strategy
  def initialize(base:, cap:)
    @base = base.to_f
    @cap  = cap.to_f
    freeze
  end

  def delay_for(attempt, **)
    fib = fibonacci(attempt)
    [@base * fib, @cap].min
  end

  private

  def fibonacci(n)
    return 0 if n <= 0
    a, b = 0, 1
    (n - 1).times { a, b = b, a + b }
    b
  end
end

Tenax.configure do |c|
  c.profile :slow_growth do |p|
    p.backoff FibonacciBackoff.new(base: 0.1, cap: 10.0)
  end
end
```

## Duck-typed strategies

The base class is for convenience. Any object responding to `#delay_for` works:

```ruby
class JitteredConstant
  def initialize(base:, jitter:, random: Random.new)
    @base = base
    @jitter = jitter
    @random = random
  end

  def delay_for(_attempt, **)
    @base + @random.rand * @jitter
  end
end
```

## Contract

A backoff strategy must:

1. Implement `#delay_for(attempt, previous_delay: nil)` returning a non-negative `Float` of seconds.
2. Be thread-safe — typically by being immutable after construction.
3. Treat `attempt` as 1-based; the first call passes `attempt: 1` after the first failure.

`previous_delay` is the delay returned by the previous call in this retry sequence, or `nil` for the first call. Stateless strategies should accept and ignore it (use `**` to silently consume the kwarg).