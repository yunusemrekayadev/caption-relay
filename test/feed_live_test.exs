defmodule CaptionRelayWeb.FeedLiveTest do
  use ExUnit.Case, async: false
  import Phoenix.ConnTest
  import Phoenix.LiveViewTest
  alias CaptionRelay.{Desk, OperatorAuth, Repo, Setup}
  alias Ecto.Adapters.SQL.Sandbox

  @endpoint CaptionRelayWeb.Endpoint

  setup do
    owner = Sandbox.start_owner!(Repo, shared: true)
    on_exit(fn -> Sandbox.stop_owner(owner) end)
    {:ok, room} = Setup.ensure_room(true)
    %{room: room}
  end

  test "public users see live updates and new mounts rehydrate the chosen track", %{
    room: room
  } do
    {:ok, viewer, html} = live(build_conn(), "/tr")
    assert html =~ "Canlı altyazı"
    assert html =~ "uyum sağlar."
    refute html =~ "Write a caption"
    assert {:ok, _} = Desk.publish(room.id, "aylin", "tr", cue("Yeni bir altyazı."))
    assert render(viewer) =~ "Yeni bir altyazı."
    {:ok, _} = Desk.publish(room.id, "aylin", "tr", cue("Bağlantı arasında alınan altyazı."))
    assert {:ok, _reconnected, restored} = live(build_conn(), "/tr")
    assert restored =~ "Bağlantı arasında alınan altyazı."
    refute restored =~ "The best spaces"
    conn = get(build_conn(), "/tr/transcript")

    assert Plug.Conn.get_resp_header(conn, "content-disposition") == [
             "attachment; filename=\"design-assembly-tr.txt\""
           ]

    assert conn.resp_body =~ "Yeni bir altyazı."
  end

  test "sign-in protects the console and revocation blocks an existing socket" do
    assert redirected_to(get(build_conn(), "/en/operator")) == "/en/sign-in"
    assert html_response(get(build_conn(), "/en/sign-in"), 200) =~ "Operator sign-in"
    assert response(get(build_conn(), "/health"), 200) == "ok"
    assert {:ok, token} = OperatorAuth.sign_in(:console_test, "aylin", "aylin-verification-42")
    assert OperatorAuth.operator(token) == "aylin"
    conn = Plug.Test.init_test_session(build_conn(), %{operator_token: token})
    assert {:ok, operator, html} = live(conn, "/en/operator")
    assert html =~ "Write a caption"

    assert render_submit(
             form(operator, "#caption-editor", cue: %{body: "New caption", speaker: "Aylin"})
           ) =~ "Caption published."

    assert render(operator) =~ "New caption"
    OperatorAuth.revoke(token)
    assert OperatorAuth.operator(token) == nil

    assert {:error, {:redirect, %{to: "/en/sign-in"}}} =
             render_click(operator, "control", %{"action" => "offer", "revision" => "1"})
  end

  test "rejects bad credentials and caps attempts for separate client addresses" do
    for _ <- 1..12 do
      assert {:error, :bad_login} =
               OperatorAuth.sign_in(:limited_client, "unregistered", "rejected-password")
    end

    assert {:error, :limited} =
             OperatorAuth.sign_in(:limited_client, "aylin", "aylin-verification-42")

    assert {:ok, _} = OperatorAuth.sign_in(:other_client, "Emre", "emre-verification-77")
  end

  defp cue(body), do: %{"body" => body, "speaker" => "Sam", "request_id" => Ecto.UUID.generate()}
end
