defmodule CaptionRelay.Repo.Migrations.CreateRelay do
  use Ecto.Migration

  def change do
    create table(:rooms) do
      add :slug, :string, null: false
      add :started_at, :utc_datetime, null: false
      add :owner, :string
      add :handoff_to, :string
      add :handoff_until, :utc_datetime
      add :revision, :integer, default: 1, null: false
      add :next_en, :bigint, default: 1, null: false
      add :next_tr, :bigint, default: 1, null: false
    end

    create unique_index(:rooms, [:slug])

    create constraint(:rooms, :valid_handoff,
             check: """
             (handoff_to IS NULL AND handoff_until IS NULL)
             OR (owner IS NOT NULL AND handoff_to IS NOT NULL AND owner <> handoff_to AND handoff_until IS NOT NULL)
             """
           )

    create table(:captions) do
      add :room_id, references(:rooms, on_delete: :delete_all), null: false
      add :sequence, :bigint, null: false
      add :language, :string, size: 2, null: false
      add :request_id, :uuid, null: false
      add :speaker, :string, size: 48, null: false
      add :body, :text, null: false
      add :actor, :string, null: false
      add :published_at, :utc_datetime, null: false
    end

    create unique_index(:captions, [:room_id, :language, :sequence])
    create unique_index(:captions, [:room_id, :request_id])

    create constraint(:captions, :valid_caption,
             check:
               "language IN ('tr', 'en') AND sequence > 0 AND char_length(body) BETWEEN 1 AND 320"
           )

    create table(:operator_sessions, primary_key: false) do
      add :digest, :binary, primary_key: true
      add :operator, :string, null: false
      add :expires_at, :utc_datetime, null: false
    end

    create index(:operator_sessions, [:expires_at])
  end
end
