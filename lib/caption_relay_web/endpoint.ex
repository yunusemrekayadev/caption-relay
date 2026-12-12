defmodule CaptionRelayWeb.Endpoint do
  use Phoenix.Endpoint, otp_app: :caption_relay

  @session_options [
    store: :cookie,
    key: "_caption_relay",
    signing_salt: "DJmZHEWF7Q",
    encryption_salt: "ek3KT1gB3V",
    same_site: "Lax",
    http_only: true,
    max_age: 28_800
  ]

  socket "/live", Phoenix.LiveView.Socket, websocket: [connect_info: [session: @session_options]]

  plug Plug.Static,
    at: "/",
    from: :caption_relay,
    gzip: false,
    only: ~w(app.css app.js media vendor)

  plug Plug.RequestId
  plug Plug.Telemetry, event_prefix: [:phoenix, :endpoint]

  plug Plug.Parsers,
    parsers: [:urlencoded, :multipart, :json],
    pass: ["*/*"],
    json_decoder: Phoenix.json_library(),
    length: 65_536

  plug :relay_session
  plug CaptionRelayWeb.Router

  defp relay_session(conn, _) do
    secure = Application.get_env(:caption_relay, :secure_cookies, false)
    Plug.Session.call(conn, Plug.Session.init(Keyword.put(@session_options, :secure, secure)))
  end
end
