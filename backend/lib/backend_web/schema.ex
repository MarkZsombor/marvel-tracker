defmodule BackendWeb.Schema do
  use Absinthe.Schema

  alias Backend.Games
  alias Backend.Games.CsvParser
  alias Backend.Games.Importer

  @max_csv_bytes 100_000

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

  object :import_error do
    field :row, non_null(:integer)
    field :reason, non_null(:string)
  end

  object :import_result do
    field :imported, non_null(:integer)
    field :skipped_duplicates, non_null(:integer)
    field :errors, non_null(list_of(non_null(:import_error)))
    field :file_error, :string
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

    field :import_games, non_null(:import_result) do
      arg(:csv, non_null(:string))

      resolve(fn _, %{csv: csv}, _ ->
        cond do
          byte_size(csv) > @max_csv_bytes ->
            {:ok, file_error("CSV is larger than 100,000 bytes.")}

          true ->
            case CsvParser.parse(csv) do
              {:error, message} -> {:ok, file_error(message)}
              {:ok, rows} -> import_rows(rows)
            end
        end
      end)
    end
  end

  defp import_rows(rows) do
    case Importer.import_rows(rows) do
      {:ok, result} -> {:ok, Map.put(result, :file_error, nil)}
      {:error, message} -> {:error, message}
    end
  end

  defp file_error(message) do
    %{imported: 0, skipped_duplicates: 0, errors: [], file_error: message}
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
