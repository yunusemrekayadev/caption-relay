defmodule CaptionRelay.Desk do
  import Ecto.Query
  alias CaptionRelay.{Caption, Cue, Repo, Room}

  @slug "design-assembly"
  @window 120
  @operators ["aylin", "emre"]

  def room, do: Repo.get_by!(Room, slug: @slug)
  def slug, do: @slug
  def peer("aylin"), do: "emre"
  def peer("emre"), do: "aylin"

  def subscribe(room_id), do: Phoenix.PubSub.subscribe(CaptionRelay.PubSub, topic(room_id))

  def snapshot(room_id, language) do
    room = Repo.get!(Room, room_id)

    captions =
      Repo.all(
        from c in caption_query(room_id, language),
          order_by: [desc: c.sequence],
          limit: @window
      )
      |> Enum.reverse()

    %{room: room, captions: captions}
  end

  def transcript(room_id, language) do
    Repo.stream(from c in caption_query(room_id, language), order_by: [asc: c.sequence])
  end

  def publish(room_id, actor, language, params, now \\ DateTime.utc_now(:second))
      when actor in @operators do
    with {:ok, fields} <- Cue.parse(params, language) do
      transact(room_id, fn room ->
        case Repo.get_by(Caption, room_id: room.id, request_id: fields.request_id) do
          nil -> insert_caption(room, actor, fields, now)
          existing -> replay(existing, actor, fields)
        end
      end)
    end
  end

  def control(room_id, actor, action, revision, now \\ DateTime.utc_now(:second))
      when actor in @operators do
    transact(room_id, fn room ->
      if room.revision == revision do
        case transition(room, actor, action, now) do
          {:ok, changes} ->
            room =
              room
              |> Ecto.Changeset.change(Map.put(changes, :revision, revision + 1))
              |> Repo.update!()

            {:changed, room}

          {:error, reason} ->
            Repo.rollback(reason)
        end
      else
        Repo.rollback(:stale_control)
      end
    end)
  end

  def pending?(room, now \\ DateTime.utc_now(:second)) do
    room.handoff_until != nil and DateTime.compare(room.handoff_until, now) == :gt
  end

  defp transition(%Room{owner: nil}, actor, :claim, _now), do: takeover(actor)

  defp transition(%Room{owner: actor} = room, actor, :offer, now) do
    if pending?(room, now) do
      {:error, :handoff_pending}
    else
      {:ok, %{handoff_to: peer(actor), handoff_until: DateTime.add(now, 300, :second)}}
    end
  end

  defp transition(%Room{handoff_to: actor} = room, actor, :accept, now) do
    if pending?(room, now), do: takeover(actor), else: {:error, :expired_handoff}
  end

  defp transition(%Room{owner: actor}, actor, :cancel, _now), do: takeover(actor)
  defp transition(%Room{owner: actor}, actor, :release, _now), do: takeover(nil)
  defp transition(_, _, _, _), do: {:error, :forbidden}

  defp takeover(actor), do: {:ok, %{owner: actor, handoff_to: nil, handoff_until: nil}}

  defp insert_caption(%Room{owner: actor} = room, actor, fields, now) do
    field = if fields.language == "en", do: :next_en, else: :next_tr
    sequence = Map.fetch!(room, field)

    attrs =
      Map.merge(fields, %{sequence: sequence, actor: actor, room_id: room.id, published_at: now})

    cue = %Caption{} |> struct!(attrs) |> Repo.insert!()
    room |> Ecto.Changeset.change(%{field => sequence + 1}) |> Repo.update!()
    {:changed, cue}
  end

  defp insert_caption(_, _, _, _), do: Repo.rollback(:forbidden)

  defp replay(existing, actor, fields) do
    if existing.actor == actor and Map.take(existing, Map.keys(fields)) == fields,
      do: {:unchanged, existing},
      else: Repo.rollback(:duplicate_conflict)
  end

  defp transact(room_id, work) do
    case Repo.transaction(fn ->
           room = Repo.one!(from r in Room, where: r.id == ^room_id, lock: "FOR UPDATE")
           work.(room)
         end) do
      {:ok, {:changed, result}} ->
        Phoenix.PubSub.broadcast(CaptionRelay.PubSub, topic(room_id), {:room_updated, room_id})
        {:ok, result}

      {:ok, {:unchanged, result}} ->
        {:ok, result}

      {:error, reason} ->
        {:error, reason}
    end
  end

  defp caption_query(room_id, language),
    do: from(c in Caption, where: c.room_id == ^room_id and c.language == ^language)

  defp topic(id), do: "room:" <> Integer.to_string(id)
end
