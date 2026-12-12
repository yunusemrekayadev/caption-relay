defmodule CaptionRelayWeb.FeedLive do
  use Phoenix.LiveView

  import CaptionRelayWeb.Components
  alias CaptionRelay.{Cue, Desk, OperatorAuth}
  alias CaptionRelayWeb.Locale
  alias Phoenix.LiveView.JS

  @reconcile_ms 12_000
  @actions %{
    "claim" => :claim,
    "offer" => :offer,
    "accept" => :accept,
    "cancel" => :cancel,
    "release" => :release
  }

  embed_templates "feed_live/*"

  @impl true
  def render(assigns), do: show(assigns)

  @impl true
  def mount(%{"locale" => locale}, session, socket) do
    token = session["operator_token"]
    page = socket.assigns.live_action
    operator = if page == :operator, do: OperatorAuth.operator(token)

    if page == :operator and is_nil(operator) do
      {:ok, redirect(socket, to: "/#{locale}/sign-in")}
    else
      room = Desk.room()

      if connected?(socket) do
        Desk.subscribe(room.id)
        Process.send_after(self(), :reconcile, @reconcile_ms)
      end

      socket =
        socket
        |> assign(
          locale: locale,
          page: page,
          token: token,
          operator: operator,
          room_id: room.id,
          demo: Application.get_env(:caption_relay, :demo, false),
          notice: nil,
          error: nil,
          draft: fresh_draft(),
          max_body: Cue.max_body()
        )
        |> load()

      {:ok, socket}
    end
  end

  @impl true
  def handle_info({:room_updated, room_id}, %{assigns: %{room_id: room_id}} = socket) do
    {:noreply, load(socket)}
  end

  def handle_info(:reconcile, socket) do
    Process.send_after(self(), :reconcile, @reconcile_ms)

    if socket.assigns.page == :operator,
      do: with_operator(socket, &load/1),
      else: {:noreply, load(socket)}
  end

  @impl true
  def handle_event("draft", %{"cue" => params}, socket) when is_map(params) do
    with_operator(socket, fn socket ->
      draft =
        Map.new(~w(speaker body request_id), fn key ->
          value =
            case params[key] do
              text when is_binary(text) and byte_size(text) <= 1_280 -> text
              _ -> ""
            end

          {key, value}
        end)

      assign(socket, draft: draft)
    end)
  end

  def handle_event("publish", %{"cue" => params}, socket) do
    with_operator(socket, fn socket ->
      %{room_id: room_id, operator: author, locale: locale, draft: draft} = socket.assigns

      case Desk.publish(room_id, author, locale, params) do
        {:ok, _cue} ->
          next = Map.put(fresh_draft(), "speaker", draft["speaker"])
          socket |> assign(draft: next, error: nil, notice: :published) |> load()

        {:error, reason} ->
          socket |> assign(error: reason, notice: nil) |> load()
      end
    end)
  end

  def handle_event("control", %{"action" => action, "revision" => revision}, socket)
      when is_map_key(@actions, action) and is_binary(revision) do
    with_operator(socket, fn socket ->
      case Integer.parse(revision) do
        {expected, ""} ->
          case Desk.control(
                 socket.assigns.room_id,
                 socket.assigns.operator,
                 @actions[action],
                 expected
               ) do
            {:ok, _room} -> socket |> assign(error: nil, notice: :control_saved) |> load()
            {:error, reason} -> socket |> assign(error: reason, notice: nil) |> load()
          end

        _ ->
          assign(socket, error: :stale_control, notice: nil)
      end
    end)
  end

  def handle_event(_event, _params, socket), do: {:noreply, socket}

  defp with_operator(%{assigns: %{operator: nil}} = socket, _work), do: {:noreply, socket}

  defp with_operator(socket, work) do
    %{token: token, operator: operator, locale: locale} = socket.assigns

    if OperatorAuth.operator(token) == operator,
      do: {:noreply, work.(socket)},
      else: {:noreply, redirect(socket, to: "/#{locale}/sign-in")}
  end

  defp load(socket) do
    %{room_id: room_id, locale: locale} = socket.assigns
    %{room: room, captions: captions} = Desk.snapshot(room_id, locale)

    assign(socket,
      room: room,
      captions: Enum.reverse(captions),
      latest: List.last(captions),
      pending: Desk.pending?(room)
    )
  end

  defp fresh_draft, do: %{"request_id" => Ecto.UUID.generate(), "speaker" => "", "body" => ""}
end
