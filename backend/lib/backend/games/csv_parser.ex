defmodule Backend.Games.CsvParser do
  @moduledoc """
  Reads a past-games CSV into row maps. No database or GraphQL code.
  """

  alias NimbleCSV.RFC4180, as: CSV

  @header [
    "Date",
    "Player 1",
    "Aspect",
    "Player 2",
    "Aspect",
    "Villain",
    "Difficulty",
    "Modulers",
    "Result",
    "Notes"
  ]
  @header_error "Header must be: " <> Enum.join(@header, ", ")
  @keys [
    nil,
    :hero,
    :aspect,
    :hero2,
    :aspect2,
    :scenario,
    :difficulty,
    :modular_sets,
    :result,
    :notes
  ]

  def parse(text) do
    records =
      text
      |> strip_bom()
      |> CSV.parse_string(skip_headers: false)
      |> Enum.reject(&blank_line?/1)

    case records do
      [header | data] ->
        cond do
          Enum.map(header, &String.trim/1) != @header -> {:error, @header_error}
          data == [] -> {:error, "No data rows found."}
          true -> {:ok, rows(data)}
        end

      [] ->
        {:error, @header_error}
    end
  rescue
    e in NimbleCSV.ParseError -> {:error, "Could not read the CSV: " <> Exception.message(e)}
  end

  defp strip_bom("\uFEFF" <> rest), do: rest
  defp strip_bom(text), do: text

  defp blank_line?([cell]), do: String.trim(cell) == ""
  defp blank_line?(_), do: false

  defp rows(data) do
    data
    |> Enum.with_index(2)
    |> Enum.map(fn {record, row} -> %{row: row, fields: fields(record)} end)
  end

  defp fields(record) do
    for {key, i} <- Enum.with_index(@keys), key != nil, into: %{} do
      {key, clean(Enum.at(record, i))}
    end
  end

  defp clean(nil), do: nil

  defp clean(value) do
    case String.trim(value) do
      "" -> nil
      trimmed -> trimmed
    end
  end
end
