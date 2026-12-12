defmodule CaptionRelay.Room do
  use Ecto.Schema

  schema "rooms" do
    field :slug, :string
    field :started_at, :utc_datetime
    field :owner, :string
    field :handoff_to, :string
    field :handoff_until, :utc_datetime
    field :revision, :integer, default: 1
    field :next_en, :integer, default: 1
    field :next_tr, :integer, default: 1
  end
end

defmodule CaptionRelay.Caption do
  use Ecto.Schema

  schema "captions" do
    belongs_to :room, CaptionRelay.Room
    field :sequence, :integer
    field :language, :string
    field :request_id, Ecto.UUID
    field :speaker, :string
    field :body, :string
    field :actor, :string
    field :published_at, :utc_datetime
  end
end
