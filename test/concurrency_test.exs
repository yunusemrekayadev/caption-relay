defmodule CaptionRelay.ConcurrencyTest do
  use ExUnit.Case, async: false
  alias CaptionRelay.{Desk, Repo, Room}
  alias Ecto.Adapters.SQL.Sandbox

  test "concurrent retry and publish allocate exactly one sequence per durable caption" do
    room =
      Sandbox.unboxed_run(Repo, fn ->
        Repo.insert!(%Room{
          slug: "verify-" <> Ecto.UUID.generate(),
          owner: "aylin",
          started_at: DateTime.utc_now(:second)
        })
      end)

    on_exit(fn -> Sandbox.unboxed_run(Repo, fn -> Repo.delete!(room) end) end)

    params = %{
      "body" => "Concurrent cue",
      "speaker" => "Sam",
      "request_id" => Ecto.UUID.generate()
    }

    jobs = [params, params, %{params | "request_id" => Ecto.UUID.generate()}]

    ids =
      jobs
      |> Task.async_stream(
        fn cue ->
          Sandbox.unboxed_run(Repo, fn ->
            {:ok, record} = Desk.publish(room.id, "aylin", "en", cue)
            record.id
          end)
        end,
        max_concurrency: 3,
        timeout: 10_000
      )
      |> Enum.map(fn {:ok, id} -> id end)

    assert length(Enum.uniq(ids)) == 2
    assert Enum.at(ids, 0) == Enum.at(ids, 1)
    snapshot = Sandbox.unboxed_run(Repo, fn -> Desk.snapshot(room.id, "en") end)
    assert Enum.map(snapshot.captions, & &1.sequence) == [1, 2]
  end
end
