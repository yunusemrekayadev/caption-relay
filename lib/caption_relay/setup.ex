defmodule CaptionRelay.Setup do
  alias CaptionRelay.{Caption, Desk, Repo, Room}

  @demo [
    {"Maya Chen", "Welcome to Design Assembly. We’re glad you’re here.",
     "Design Assembly’ye hoş geldiniz. Burada olmanıza sevindik."},
    {"Maya Chen", "Today we’re talking about what it means to design for belonging.",
     "Bugün, aidiyet için tasarım yapmanın ne anlama geldiğini konuşacağız."},
    {"Sam Rivera", "Accessibility is a conversation we have with the people who use a space.",
     "Erişilebilirlik, bir alanı kullanan insanlarla kurduğumuz bir diyalogdur."},
    {"Sam Rivera", "We can start by looking at who gets left out of the decisions we make.",
     "Aldığımız kararların kimleri dışarıda bıraktığına bakarak başlayabiliriz."},
    {"Sam Rivera",
     "The best spaces don’t ask people to adapt. They adapt to the people who use them.",
     "En iyi mekânlar insanlardan uyum sağlamalarını istemez. Kendileri, onları kullanan insanlara uyum sağlar."}
  ]

  def bootstrap do
    {:ok, _started} = Application.ensure_all_started(:caption_relay)

    {:ok, _versions, _apps} =
      Ecto.Migrator.with_repo(Repo, &Ecto.Migrator.run(&1, :up, all: true))

    {:ok, _room} = ensure_room(Application.get_env(:caption_relay, :demo, false))
  end

  def ensure_room(demo?) do
    Repo.transaction(fn ->
      start = DateTime.add(DateTime.utc_now(:second), if(demo?, do: -90, else: 0), :second)
      slug = Desk.slug()

      case Repo.insert_all(
             Room,
             [%{slug: slug, started_at: start, owner: if(demo?, do: "aylin")}],
             on_conflict: :nothing,
             conflict_target: [:slug]
           ) do
        {1, _} when demo? -> seed(Repo.get_by!(Room, slug: slug))
        _ -> Repo.get_by!(Room, slug: slug)
      end
    end)
  end

  defp seed(room) do
    cues =
      @demo
      |> Enum.with_index(1)
      |> Enum.flat_map(fn {{speaker, english, turkish}, sequence} ->
        at = DateTime.add(room.started_at, sequence * 12, :second)

        for {language, body} <- [{"en", english}, {"tr", turkish}] do
          %{
            room_id: room.id,
            sequence: sequence,
            language: language,
            request_id: Ecto.UUID.generate(),
            speaker: speaker,
            body: body,
            actor: "demo",
            published_at: at
          }
        end
      end)

    Repo.insert_all(Caption, cues)
    next = length(@demo) + 1
    room |> Ecto.Changeset.change(%{next_en: next, next_tr: next}) |> Repo.update!()
  end
end
