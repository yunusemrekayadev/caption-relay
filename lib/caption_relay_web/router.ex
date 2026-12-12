defmodule CaptionRelayWeb.Router do
  use Phoenix.Router
  import Phoenix.LiveView.Router

  pipeline :browser do
    plug :accepts, ["html", "text"]
    plug :fetch_session
    plug :fetch_live_flash
    plug :put_root_layout, html: {CaptionRelayWeb.Layouts, :root}
    plug :protect_from_forgery

    plug :put_secure_browser_headers, %{
      "content-security-policy" =>
        "default-src 'self'; base-uri 'self'; frame-ancestors 'none'; object-src 'none'; form-action 'self'",
      "referrer-policy" => "same-origin"
    }

    plug :no_store
  end

  pipeline :localized do
    plug :locale
  end

  scope "/", CaptionRelayWeb do
    get "/health", PagesController, :health
    pipe_through :browser
    get "/", PagesController, :home
  end

  scope "/:locale", CaptionRelayWeb do
    pipe_through [:browser, :localized]
    get "/sign-in", SessionController, :new
    post "/sign-in", SessionController, :create
    post "/sign-out", SessionController, :delete
    get "/transcript", PagesController, :transcript

    live_session :audience do
      live "/", FeedLive, :audience
    end

    live_session :operators do
      live "/operator", FeedLive, :operator
    end
  end

  defp no_store(conn, _), do: put_resp_header(conn, "cache-control", "no-store")

  defp locale(%{path_params: %{"locale" => value}} = conn, _) when value in ["en", "tr"],
    do: assign(conn, :locale, value)

  defp locale(conn, _), do: conn |> send_resp(404, "Not found") |> halt()
end
