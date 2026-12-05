defmodule Vibeflow.SiteSettings do
  alias Vibeflow.Repo

  @doc """
  Returns the halloween_enabled setting as a boolean. Defaults to false.
  """
  def halloween_enabled? do
    result = Repo.query!("SELECT value FROM site_settings WHERE key = $1", ["halloween_enabled"])

    case result.rows do
      [[value]] -> String.downcase(value) == "true"
      _ -> false
    end
  end

  @doc """
  Sets the halloween_enabled setting.
  """
  def set_halloween_enabled(enabled) do
    value = if enabled, do: "true", else: "false"

    Repo.query!("""
      INSERT INTO site_settings (key, value, description, inserted_at, updated_at)
      VALUES ($1, $2, $3, NOW(), NOW())
      ON CONFLICT (key) DO UPDATE SET value = $2, updated_at = NOW()
    """, ["halloween_enabled", value, "Halloween theme enabled"])
  end
end
