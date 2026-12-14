defmodule Vibeflow.Repo.Migrations.AddMusicTrackIdToPosts do
  use Ecto.Migration

  # Idempotent: some environments (e.g. Neon) already have the column from an
  # earlier schema revision but no record of this migration version.
  def up do
    execute("""
    ALTER TABLE posts ADD COLUMN IF NOT EXISTS music_track_id bigint REFERENCES music_tracks(id) ON DELETE SET NULL
    """)

    execute("""
    DO $$
    BEGIN
      IF NOT EXISTS (
        SELECT 1 FROM pg_constraint WHERE conname = 'posts_music_track_id_fkey'
      ) THEN
        ALTER TABLE posts
          ADD CONSTRAINT posts_music_track_id_fkey
          FOREIGN KEY (music_track_id) REFERENCES music_tracks(id) ON DELETE SET NULL;
      END IF;
    END $$
    """)

    execute("CREATE INDEX IF NOT EXISTS posts_music_track_id_index ON posts (music_track_id)")
  end

  def down do
    execute("ALTER TABLE posts DROP COLUMN IF EXISTS music_track_id")
  end
end
