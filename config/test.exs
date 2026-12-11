import Config

# The Swoosh adapter makes its calls with this package's client, so Swoosh needs no API client of its own.
config :swoosh, :api_client, false

# The conformance mock answers 599 to a request that differs from the case.
config :plug, :statuses, %{599 => "Request Differs"}
