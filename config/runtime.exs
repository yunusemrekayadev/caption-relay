import Config

database =
  System.get_env("POSTGRES_DB", if(config_env() == :test, do: "caption_test", else: "caption"))

database = if config_env() == :test, do: database <> "_isolated", else: database

config :caption_relay, CaptionRelay.Repo,
  hostname: System.get_env("POSTGRES_HOST", "localhost"),
  username: System.get_env("POSTGRES_USER", "caption"),
  password: System.get_env("POSTGRES_PASSWORD"),
  database: database,
  pool_size: if(config_env() == :test, do: 14, else: 10)

if config_env() == :test do
  config :caption_relay, :operators, [
    {"aylin", "aylin-verification-42"},
    {"emre", "emre-verification-77"}
  ]
end

if config_env() == :prod do
  host = System.get_env("RELAY_HOST", "127.0.0.1")
  https = System.get_env("RELAY_HTTPS", "false") == "true"
  scheme = if https, do: "https", else: "http"
  public_port = System.get_env("RELAY_PUBLIC_PORT", "4207") |> String.to_integer()
  origin = URI.to_string(%URI{scheme: scheme, host: host, port: public_port})
  secret = System.fetch_env!("RELAY_SECRET")

  if byte_size(secret) < 64, do: raise("RELAY_SECRET must contain at least 64 bytes")

  config :caption_relay, CaptionRelayWeb.Endpoint,
    server: System.get_env("PHX_SERVER") == "true",
    http: [ip: {0, 0, 0, 0}, port: 4000],
    url: [scheme: scheme, host: host, port: public_port],
    check_origin: [origin],
    secret_key_base: secret

  config :caption_relay, :secure_cookies, https
  config :caption_relay, :demo, System.get_env("RELAY_DEMO") == "true"

  config :caption_relay, :operators, [
    {"aylin", System.fetch_env!("AYLIN_PASSWORD")},
    {"emre", System.fetch_env!("EMRE_PASSWORD")}
  ]
end
