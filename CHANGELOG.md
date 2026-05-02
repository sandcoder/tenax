# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

## [0.1.0] - 2026-05-02

### Added

- Initial release.
- Requires Ruby 3.2 or later.
- `Tenax.run(profile_name) { ... }` returns a structured `Tenax::Result`.
- Configuration DSL via `Tenax.configure` with named profiles.
- Backoff strategies: `:constant`, `:linear`, `:exponential`, `:decorrelated_jitter`.
- Pluggable instrumentation via any object responding to `#emit(event, payload)`.
- Error hierarchy rooted at `Tenax::Error` with structured attributes.
- Result objects supporting branching, callbacks, and pattern matching.