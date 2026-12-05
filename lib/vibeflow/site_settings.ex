defmodule Vibeflow.SiteSettings do
  alias Vibeflow.Repo
  alias Vibeflow.SiteSetting

  @doc """
  Returns the halloween_enabled setting as a boolean. Defaults to false.
  """
  def halloween_enabled? do
    case Repo.get_by(SiteSetting, key: "halloween_enabled") do
      %SiteSetting{value: value} -> String.downcase(value) == "true"
      nil -> false
    end
  end

  @doc """
  Sets the halloween_enabled setting.
  """
  def set_halloween_enabled(enabled) do
    value = if enabled, do: "true", else: "false"

    case Repo.get_by(SiteSetting, key: "halloween_enabled") do
      nil ->
        %SiteSetting{}
        |> SiteSetting.changeset(%{key: "halloween_enabled", value: value, description: "Halloween theme enabled"})
        |> Repo.insert()

      %SiteSetting{} = setting ->
        setting
        |> SiteSetting.changeset(%{key: "halloween_enabled", value: value})
        |> Repo.update()
    end
  end
end
