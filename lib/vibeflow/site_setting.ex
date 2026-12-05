defmodule Vibeflow.SiteSetting do
  use Ecto.Schema
  import Ecto.Changeset

  @primary_key {:id, :binary_id, autogenerate: false}
  schema "site_settings" do
    field(:id, :binary_id)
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
