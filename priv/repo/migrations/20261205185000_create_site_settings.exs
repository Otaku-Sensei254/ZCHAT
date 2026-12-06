defmodule Vibeflow.Repo.Migrations.CreateSiteSettings do
  use Ecto.Migration

  def change do
    execute "CREATE EXTENSION IF NOT EXISTS pgcrypto"

    create table(:site_settings, primary_key: false) do
      add :id, :uuid, primary_key: true, default: fragment("gen_random_uuid()")
      add :key, :string, null: false
      add :value, :string, null: false
      add :description, :string

      timestamps()
    end

    create unique_index(:site_settings, [:key])
  end
end
