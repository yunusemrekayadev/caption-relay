defmodule CaptionRelayWeb.PagesController do
  use Phoenix.Controller, formats: [:html, :text]
  alias CaptionRelay.{Desk, Repo}
  alias CaptionRelayWeb.Locale

  def home(conn, _), do: redirect(conn, to: "/en")

  def health(conn, _) do
    case Repo.query("SELECT id FROM rooms LIMIT 1") do
      {:ok, %{num_rows: 1}} -> send_resp(conn, 200, "ok")
      _ -> send_resp(conn, 503, "unavailable")
    end
  end

  def transcript(conn, %{"locale" => locale}) do
    room = Desk.room()

    {:ok, response} =
      Repo.transaction(fn ->
        connection =
          conn
          |> put_resp_content_type("text/plain")
          |> put_resp_header(
            "content-disposition",
            ~s(attachment; filename="design-assembly-#{locale}.txt")
          )
          |> send_chunked(200)

        Enum.reduce_while(Desk.transcript(room.id, locale), connection, fn cue, connection ->
          case chunk(connection, "[#{Locale.elapsed(cue, room)}] #{cue.speaker}\n#{cue.body}\n\n") do
            {:ok, connection} -> {:cont, connection}
            {:error, _closed} -> {:halt, connection}
          end
        end)
      end)

    response
  end
end

defmodule CaptionRelayWeb.ErrorHTML do
  use Phoenix.Component

  def render(template, _assigns), do: Phoenix.Controller.status_message_from_template(template)
end
