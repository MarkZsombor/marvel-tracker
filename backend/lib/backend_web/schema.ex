defmodule BackendWeb.Schema do
  use Absinthe.Schema

  alias Backend.Games

  object :game do
    field :id, non_null(:id)
    field :hero, non_null(:string)
    field :scenario, non_null(:string)
    field :won, :boolean
    field :hero2, :string
    field :aspect, :string
    field :aspect2, :string
    field :modular_sets, :string
    field :difficulty, :string
    field :notes, :string
    field :inserted_at, non_null(:string)
  end

  query do
    field :games, non_null(list_of(non_null(:game))) do
      resolve(fn _, _, _ -> {:ok, Games.list_games()} end)
    end
  end

  mutation do
    field :create_game, :game do
      arg(:hero, non_null(:string))
      arg(:scenario, non_null(:string))
      arg(:won, :boolean)
      arg(:hero2, :string)
      arg(:aspect, :string)
      arg(:aspect2, :string)
      arg(:modular_sets, :string)
      arg(:difficulty, :string)
      arg(:notes, :string)

      resolve(fn _, args, _ ->
        case Games.create_game(args) do
          {:ok, game} -> {:ok, game}
          {:error, changeset} -> {:error, format_errors(changeset)}
        end
      end)
    end

    field :delete_game, :boolean do
      arg(:id, non_null(:id))

      resolve(fn _, %{id: id}, _ ->
        case Games.delete_game(id) do
          {:ok, _} -> {:ok, true}
          {:error, :not_found} -> {:error, "Game not found"}
        end
      end)
    end
  end

  defp format_errors(changeset) do
    Enum.map_join(
      Ecto.Changeset.traverse_errors(changeset, fn {msg, _} -> msg end),
      ", ",
      fn {field, msgs} ->
        "#{field} #{Enum.join(msgs, ", ")}"
      end
    )
  end
end
