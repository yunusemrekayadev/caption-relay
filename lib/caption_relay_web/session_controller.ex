defmodule CaptionRelayWeb.SessionController do
  use Phoenix.Controller, formats: [:html]
  alias CaptionRelay.OperatorAuth

  def new(conn, %{"locale" => locale}) do
    if OperatorAuth.operator(get_session(conn, :operator_token)) do
      redirect(conn, to: "/#{locale}/operator")
    else
      render(conn, :new, locale: locale, error: nil)
    end
  end

  def create(conn, %{"locale" => locale} = params) do
    case OperatorAuth.sign_in(conn.remote_ip, params["username"], params["password"]) do
      {:ok, token} ->
        OperatorAuth.revoke(get_session(conn, :operator_token))

        conn
        |> configure_session(renew: true)
        |> clear_session()
        |> put_session(:operator_token, token)
        |> redirect(to: "/#{locale}/operator")

      {:error, error} ->
        status = if error == :limited, do: 429, else: 401
        conn |> put_status(status) |> render(:new, locale: locale, error: error)
    end
  end

  def delete(conn, %{"locale" => locale}) do
    OperatorAuth.revoke(get_session(conn, :operator_token))
    conn |> configure_session(drop: true) |> redirect(to: "/#{locale}")
  end
end
