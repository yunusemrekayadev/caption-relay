defmodule CaptionRelay.Application do
  use Application

  @impl true
  def start(_type, _args) do
    children = [
      CaptionRelay.Repo,
      {Phoenix.PubSub, name: CaptionRelay.PubSub},
      CaptionRelay.OperatorAuth,
      CaptionRelayWeb.Endpoint
    ]

    Supervisor.start_link(children, strategy: :one_for_one, name: CaptionRelay.Supervisor)
  end
end

defmodule CaptionRelay.Repo do
  use Ecto.Repo, otp_app: :caption_relay, adapter: Ecto.Adapters.Postgres
end
