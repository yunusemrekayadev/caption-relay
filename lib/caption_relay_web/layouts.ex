defmodule CaptionRelayWeb.Layouts do
  use Phoenix.Component
  alias CaptionRelayWeb.Locale

  def root(assigns) do
    assigns = Map.put(assigns, :locale, assigns.conn.assigns[:locale] || "en")

    ~H"""
    <!DOCTYPE html>
    <html lang={@locale}>
      <head>
        <meta charset="utf-8" />
        <meta name="viewport" content="width=device-width, initial-scale=1" />
        <meta name="theme-color" content="#f7f6fa" />
        <meta name="csrf-token" content={Plug.CSRFProtection.get_csrf_token()} />
        <link rel="icon" href="/media/relay.svg" type="image/svg+xml" />
        <link rel="stylesheet" href="/app.css" phx-track-static />
        <script src="/vendor/phoenix.js" defer phx-track-static>
        </script>
        <script src="/vendor/live-view.js" defer phx-track-static>
        </script>
        <script src="/app.js" defer phx-track-static>
        </script>
        <title>Caption Relay · {Locale.text(@locale, :event_title)}</title>
      </head>
      <body>{@inner_content}</body>
    </html>
    """
  end
end
