defmodule Vibeflow.SiteSetting do
  use Ecto.Schema
  import Ecto.Changeset

  schema "site_settings" do
    field(:id, :integer, primary_key: true)
    field(:key, :string)
    field(:value, :string)
    field(:description, :string)

    timestamps()
  end

  def changeset(site_setting, attrs) do
    site_setting
    |> cast(attrs, [:key, :value, :description])
    |> validate_required([:key, :value])
    |> unique_constraint(:key)
  end
end
