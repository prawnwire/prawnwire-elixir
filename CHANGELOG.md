# Changelog

All notable changes to this package are documented here. The format follows
[Keep a Changelog](https://keepachangelog.com/en/1.1.0/) and the package follows
[Semantic Versioning](https://semver.org/).

## [Unreleased]

## [0.1.0] - 2026-12-11

### Added

- `Prawnwire.client/1` and every operation of the API: `Prawnwire.me/1`, `Prawnwire.Emails` (`send`, `send_batch`,
  `list`, `get`), `Prawnwire.Suppressions`, `Prawnwire.Domains`, `Prawnwire.Members`, `Prawnwire.Plans`,
  `Prawnwire.Contacts`, `Prawnwire.Lists`, `Prawnwire.Fields`, `Prawnwire.Tags`, `Prawnwire.Hooks`,
  `Prawnwire.AgentMailboxes` (with `Messages` and `Threads`) and `Prawnwire.AgentWebhooks`.
- `Prawnwire.Error` with `status`, `code`, `message`, `retry_after` and `cause`, for the email style error body, the
  agent style error body, any other answer, network failures (`"network_error"`) and timeouts (`"timeout"`).
- `Prawnwire.Webhooks.verify_signature/4` for the `Prawnwire-Signature` header.
- `Swoosh.Adapters.Prawnwire`, a Swoosh adapter with `deliver/2` and `deliver_many/2`. Swoosh is an optional
  dependency.
- The API key falls back to `config :prawnwire, :api_key`, then the `PRAWNWIRE_API_KEY` environment variable, and is
  redacted when a client is inspected.
- No automatic retries: Req's retries are turned off.
- Built on Req and Jason. Elixir 1.15 and newer.
