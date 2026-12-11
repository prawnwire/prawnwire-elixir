import Config

# The package has no configuration of its own. Only the test environment sets anything.
if config_env() == :test, do: import_config("test.exs")
