defmodule CaptionRelay.DeskTest do
  use ExUnit.Case, async: false

  alias CaptionRelay.{Desk, Repo, Room, Setup}
  alias Ecto.Adapters.SQL.Sandbox

  setup do
    owner = Sandbox.start_owner!(Repo, shared: true)
    on_exit(fn -> Sandbox.stop_owner(owner) end)
    {:ok, room} = Setup.ensure_room(false)
    %{room: room}
  end

  test "sequences independent language tracks and validates replay payloads", %{room: room} do
    assert {:ok, _} = Desk.control(room.id, "aylin", :claim, 1)
    :ok = Desk.subscribe(room.id)

    original = cue("Hello")
    assert {:ok, english} = Desk.publish(room.id, "aylin", "en", original)
    assert_receive {:room_updated, id}
    assert id == room.id
    assert {:ok, ^english} = Desk.publish(room.id, "aylin", "en", original)
    refute_receive {:room_updated, _}, 30

    assert {:error, :duplicate_conflict} =
             Desk.publish(room.id, "aylin", "en", %{original | "body" => "Changed"})

    assert {:ok, %{sequence: 1}} = Desk.publish(room.id, "aylin", "tr", cue("Merhaba"))
    assert {:ok, %{sequence: 2}} = Desk.publish(room.id, "aylin", "en", cue("Welcome"))
    assert Enum.map(Desk.snapshot(room.id, "en").captions, & &1.body) == ["Hello", "Welcome"]
    assert Enum.map(Desk.snapshot(room.id, "tr").captions, & &1.body) == ["Merhaba"]
  end

  test "keeps the current owner until the named peer accepts a fresh handoff", %{room: room} do
    now = DateTime.utc_now(:second)
    assert {:error, :forbidden} = Desk.publish(room.id, "emre", "en", cue("Early"))
    assert {:ok, %{revision: 2}} = Desk.control(room.id, "aylin", :claim, 1, now)
    assert {:error, :stale_control} = Desk.control(room.id, "emre", :claim, 1, now)
    assert {:ok, offered} = Desk.control(room.id, "aylin", :offer, 2, now)
    assert Desk.pending?(offered, now)
    assert {:error, :handoff_pending} = Desk.control(room.id, "aylin", :offer, 3, now)
    assert {:error, :forbidden} = Desk.control(room.id, "aylin", :accept, 3, now)

    assert {:error, :expired_handoff} =
             Desk.control(room.id, "emre", :accept, 3, DateTime.add(now, 300, :second))

    assert {:ok, %{revision: 4}} = Desk.control(room.id, "aylin", :cancel, 3, now)
    assert {:ok, %{revision: 5}} = Desk.control(room.id, "aylin", :offer, 4, now)
    before = cue("Aylin is still live")
    assert {:ok, published} = Desk.publish(room.id, "aylin", "en", before, now)
    assert {:ok, %{owner: "emre", revision: 6}} = Desk.control(room.id, "emre", :accept, 5, now)
    assert {:ok, ^published} = Desk.publish(room.id, "aylin", "en", before, now)
    assert {:error, :forbidden} = Desk.publish(room.id, "aylin", "en", cue("Stale operator"))
    assert {:ok, %{sequence: 2}} = Desk.publish(room.id, "emre", "en", cue("Emre is live"))
    assert {:ok, %{owner: nil}} = Desk.control(room.id, "emre", :release, 6, now)
  end

  test "opens an existing event without replacing it", %{room: room} do
    assert {:ok, %Room{id: id, owner: nil}} = Setup.ensure_room(true)
    assert id == room.id
    assert Desk.snapshot(id, "en").captions == []
  end

  defp cue(body),
    do: %{"body" => body, "speaker" => "Sam Rivera", "request_id" => Ecto.UUID.generate()}
end
