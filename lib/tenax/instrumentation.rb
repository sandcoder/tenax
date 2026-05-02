# frozen_string_literal: true

module Tenax
  # Pluggable observability sink. Subclass or duck-type to integrate with
  # StatsD, OpenTelemetry, ActiveSupport::Notifications, etc.
  module Instrumentation
    # No-op default. Used when the user hasn't configured an instrumentation sink.
    class Null
      def emit(_event_name, _payload = {}); end
    end

    # TODO: define event taxonomy in Step 12
  end
end