defmodule Vibeflow.Repo.Migrations.AddIdToSiteSettings do
  use Ecto.Migration

  def up do
    execute "ALTER TABLE site_settings ADD COLUMN id BIGSERIAL PRIMARY KEY"
  end

  def down do
    execute "ALTER TABLE site_settings DROP COLUMN id"
  end
end
