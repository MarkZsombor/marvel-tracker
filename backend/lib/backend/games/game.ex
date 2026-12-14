defmodule Backend.Games.Game do
  use Ecto.Schema
  import Ecto.Changeset

  @free_text [:hero2, :aspect, :aspect2, :difficulty, :notes, :modular_sets]

  schema "games" do
    field :hero, :string
    field :scenario, :string
    field :won, :boolean
    field :hero2, :string
    field :aspect, :string
    field :aspect2, :string
    field :difficulty, :string
    field :notes, :string
    field :modular_sets, :string

    timestamps(type: :utc_datetime)
  end

  def changeset(game, attrs) do
    game
    |> cast(attrs, [:hero, :scenario, :won | @free_text])
    |> normalize_free_text()
    |> validate_required([:hero, :scenario])
    |> validate_aspect2()
    |> validate_free_text_length()
  end

  defp normalize_free_text(changeset) do
    Enum.reduce(@free_text, changeset, fn field, cs ->
      case get_change(cs, field) do
        value when is_binary(value) ->
          case String.trim(value) do
            "" -> put_change(cs, field, nil)
            trimmed -> put_change(cs, field, trimmed)
          end

        _ ->
          cs
      end
    end)
  end

  defp validate_aspect2(changeset) do
    if get_field(changeset, :hero2) == nil and get_field(changeset, :aspect2) != nil do
      add_error(changeset, :aspect2, "requires a second hero")
    else
      changeset
    end
  end

  defp validate_free_text_length(changeset) do
    Enum.reduce([:hero, :scenario | @free_text], changeset, fn field, cs ->
      validate_length(cs, field, max: 255, count: :codepoints)
    end)
  end
end
