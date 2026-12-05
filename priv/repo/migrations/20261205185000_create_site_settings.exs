defmodule Vibeflow.Repo.Migrations.CreateSiteSettings do
  use Ecto.Migration

  def change do
    create table(:site_settings) do
      add :key, :string, null: false
      add :value, :string, null: false
      add :description, :string

      timestamps()
    end

    create unique_index(:site_settings, [:key])
  end
end
