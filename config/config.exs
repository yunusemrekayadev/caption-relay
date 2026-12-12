import Config

config :caption_relay, ecto_repos: [CaptionRelay.Repo]

config :caption_relay, CaptionRelayWeb.Endpoint,
  adapter: Bandit.PhoenixAdapter,
  pubsub_server: CaptionRelay.PubSub,
  live_view: [signing_salt: "rV2QPspDfB8g"],
  render_errors: [formats: [html: CaptionRelayWeb.ErrorHTML], layout: false]

config :phoenix, :json_library, Jason
config :phoenix, :filter_parameters, ["password", "credential", "token", "body"]
config :logger, :default_formatter, format: "[$level] $message\n"
config :logger, level: :warning

if config_env() == :test do
  config :caption_relay, CaptionRelay.Repo, pool: Ecto.Adapters.SQL.Sandbox

  config :caption_relay, CaptionRelayWeb.Endpoint,
    secret_key_base: String.duplicate("test-secret-", 8),
    server: false,
    check_origin: false
end
