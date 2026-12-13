defmodule Vibeflow.Repo.Migrations.AddIdToSiteSettings do
  use Ecto.Migration

  def up do
    execute "CREATE EXTENSION IF NOT EXISTS pgcrypto"
    execute "ALTER TABLE site_settings ADD COLUMN IF NOT EXISTS id UUID PRIMARY KEY DEFAULT gen_random_uuid()"
  end

  def down do
    execute "ALTER TABLE site_settings DROP COLUMN id"
  end
end
