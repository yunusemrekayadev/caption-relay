defmodule CaptionRelay.OperatorAuth do
  use GenServer
  import Ecto.Query
  alias CaptionRelay.{OperatorSession, Repo}

  @ttl 8 * 60 * 60
  @window 60
  @attempts 12
  @rounds 310_000

  def start_link(_), do: GenServer.start_link(__MODULE__, nil, name: __MODULE__)

  def sign_in(address, username, password)
      when is_binary(username) and is_binary(password) and byte_size(username) <= 40 and
             byte_size(password) <= 128 do
    username = username |> String.trim() |> String.downcase()

    with {:ok, salt, expected, known?} <-
           GenServer.call(__MODULE__, {:attempt, address, username}),
         true <- Plug.Crypto.secure_compare(expected, digest_password(password, salt)) and known? do
      session(username)
    else
      {:error, :limited} = error -> error
      _ -> {:error, :bad_login}
    end
  end

  def sign_in(_, _, _), do: {:error, :bad_login}

  def operator(token) when is_binary(token) and byte_size(token) == 43 do
    now = DateTime.utc_now(:second)
    digest = :crypto.hash(:sha256, token)

    Repo.one(
      from s in OperatorSession,
        where: s.digest == ^digest and s.expires_at > ^now,
        select: s.operator
    )
  end

  def operator(_), do: nil

  def revoke(token) when is_binary(token) and byte_size(token) == 43 do
    digest = :crypto.hash(:sha256, token)
    Repo.delete_all(from s in OperatorSession, where: s.digest == ^digest)
    :ok
  end

  def revoke(_), do: :ok

  @impl true
  def init(_) do
    operators = Application.fetch_env!(:caption_relay, :operators)
    [first, second] = Enum.map(operators, &elem(&1, 1))

    if first == second or Enum.any?([first, second], &(byte_size(&1) not in 16..128)),
      do: raise("Set distinct operator passwords of 16–128 bytes")

    credentials =
      Map.new(operators, fn {name, password} ->
        salt = :crypto.strong_rand_bytes(24)
        {name, {salt, digest_password(password, salt)}}
      end)

    Process.send_after(self(), :prune, @window * 1000)
    {:ok, {credentials, %{}}}
  end

  @impl true
  def handle_call({:attempt, address, name}, _caller, {credentials, buckets}) do
    now = System.monotonic_time(:second)
    {until, count} = Map.get(buckets, address, {now, 0})
    {until, count} = if now >= until, do: {now + @window, 0}, else: {until, count}

    if count >= @attempts do
      {:reply, {:error, :limited}, {credentials, buckets}}
    else
      {salt, expected} = Map.get(credentials, name, Map.fetch!(credentials, "aylin"))

      {:reply, {:ok, salt, expected, Map.has_key?(credentials, name)},
       {credentials, Map.put(buckets, address, {until, count + 1})}}
    end
  end

  @impl true
  def handle_info(:prune, {credentials, buckets}) do
    now = System.monotonic_time(:second)
    Process.send_after(self(), :prune, @window * 1000)
    {:noreply, {credentials, Map.reject(buckets, fn {_, {until, _}} -> until <= now end)}}
  end

  defp session(username) do
    token = Base.url_encode64(:crypto.strong_rand_bytes(32), padding: false)
    now = DateTime.utc_now(:second)
    Repo.delete_all(from s in OperatorSession, where: s.expires_at <= ^now)

    Repo.insert_all(OperatorSession, [
      %{
        digest: :crypto.hash(:sha256, token),
        operator: username,
        expires_at: DateTime.add(now, @ttl, :second)
      }
    ])

    {:ok, token}
  end

  defp digest_password(password, salt),
    do: :crypto.pbkdf2_hmac(:sha256, password, salt, @rounds, 32)
end

defmodule CaptionRelay.OperatorSession do
  use Ecto.Schema

  @primary_key {:digest, :binary, autogenerate: false}
  schema "operator_sessions" do
    field :operator, :string
    field :expires_at, :utc_datetime
  end
end
