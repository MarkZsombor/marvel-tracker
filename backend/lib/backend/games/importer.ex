defmodule Backend.Games.Importer do
  @moduledoc """
  Saves parsed CSV rows as games. Validates each row, skips duplicates, and runs all inserts in one transaction.
  """

  alias Backend.Games
  alias Backend.Games.Game
  alias Backend.Repo

  @key_fields [:hero, :aspect, :hero2, :aspect2, :scenario, :difficulty, :modular_sets, :won]
  @labels %{
    hero: "Player 1",
    hero2: "Player 2",
    aspect: "Aspect",
    aspect2: "Aspect (second column)",
    scenario: "Villain",
    difficulty: "Difficulty",
    modular_sets: "Modulers",
    notes: "Notes",
    won: "Result"
  }

  def import_rows(rows, opts \\ []) do
    insert = Keyword.get(opts, :insert, &Repo.insert/1)
    counts = Enum.frequencies_by(Games.list_games(), &key/1)

    case Repo.transaction(fn -> Enum.reduce(rows, initial(counts), &process(&1, &2, insert)) end) do
      {:ok, acc} ->
        {:ok,
         %{
           imported: acc.imported,
           skipped_duplicates: acc.skipped,
           errors: Enum.reverse(acc.errors)
         }}

      {:error, _} ->
        {:error, "Import failed, nothing was saved."}
    end
  rescue
    e -> {:error, "Import failed, nothing was saved: " <> Exception.message(e)}
  end

  defp initial(counts), do: %{counts: counts, imported: 0, skipped: 0, errors: []}

  defp process(%{row: row, fields: fields}, acc, insert) do
    case won(fields.result) do
      :error ->
        add_error(acc, row, "Result must be W or L")

      {:ok, won} ->
        changeset = Game.changeset(%Game{}, attrs(fields, won))

        if changeset.valid? do
          save(changeset, acc, insert)
        else
          add_error(acc, row, changeset_reason(changeset))
        end
    end
  end

  defp save(changeset, acc, insert) do
    k = changeset |> Ecto.Changeset.apply_changes() |> key()

    if Map.get(acc.counts, k, 0) > 0 do
      %{acc | counts: Map.update!(acc.counts, k, &(&1 - 1)), skipped: acc.skipped + 1}
    else
      case insert.(changeset) do
        {:ok, _} -> %{acc | imported: acc.imported + 1}
        {:error, _} -> Repo.rollback(:insert_failed)
      end
    end
  end

  defp add_error(acc, row, reason),
    do: %{acc | errors: [%{row: row, reason: reason} | acc.errors]}

  defp won(result) do
    case String.upcase(String.trim(result || "")) do
      "W" -> {:ok, true}
      "L" -> {:ok, false}
      _ -> :error
    end
  end

  defp attrs(fields, won) do
    %{
      hero: fields.hero,
      aspect: fields.aspect,
      hero2: fields.hero2,
      aspect2: fields.aspect2,
      scenario: fields.scenario,
      difficulty: fields.difficulty,
      modular_sets: fields.modular_sets,
      notes: fields.notes,
      won: won
    }
  end

  defp changeset_reason(changeset) do
    changeset
    |> Ecto.Changeset.traverse_errors(fn {msg, _} -> msg end)
    |> Enum.flat_map(fn {field, msgs} ->
      Enum.map(msgs, &"#{Map.get(@labels, field, field)} #{&1}")
    end)
    |> Enum.join(", ")
  end

  defp key(game) do
    Map.new(@key_fields, fn field -> {field, normalize(Map.get(game, field))} end)
  end

  defp normalize(value) when is_binary(value) do
    case value |> String.trim() |> String.downcase() do
      "" -> nil
      trimmed -> trimmed
    end
  end

  defp normalize(value), do: value
end
