defmodule Backend.Games.Game do
  use Ecto.Schema
  import Ecto.Changeset

  schema "games" do
    field :hero, :string
    field :scenario, :string
    field :won, :boolean, default: false

    timestamps(type: :utc_datetime)
  end

  def changeset(game, attrs) do
    game
    |> cast(attrs, [:hero, :scenario, :won])
    |> validate_required([:hero, :scenario])
  end
end
