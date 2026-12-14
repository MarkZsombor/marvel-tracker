defmodule Backend.Games.CsvParserTest do
  use ExUnit.Case, async: true

  alias Backend.Games.CsvParser

  @header "Date,Player 1,Aspect,Player 2,Aspect,Villain,Difficulty,Modulers,Result,Notes"
  @data "2026-01-01,Spider-Man,Leadership,Ms. Marvel,Aggression,Rhino,Expert,Standard,W,Close one"

  defp csv(lines), do: Enum.join(lines, "\n")

  test "accepts the exact header and numbers the first data row 2" do
    assert {:ok, [%{row: 2, fields: fields}]} = CsvParser.parse(csv([@header, @data]))

    assert fields == %{
             hero: "Spider-Man",
             aspect: "Leadership",
             hero2: "Ms. Marvel",
             aspect2: "Aggression",
             scenario: "Rhino",
             difficulty: "Expert",
             modular_sets: "Standard",
             result: "W",
             notes: "Close one"
           }
  end

  test "accepts header cells with surrounding spaces" do
    header =
      " Date , Player 1 ,Aspect, Player 2,Aspect ,Villain,Difficulty,Modulers,Result,Notes "

    assert {:ok, [_]} = CsvParser.parse(csv([header, @data]))
  end

  test "rejects a header with a missing, reordered, or renamed column" do
    expected =
      {:error,
       "Header must be: Date, Player 1, Aspect, Player 2, Aspect, Villain, Difficulty, Modulers, Result, Notes"}

    missing = "Date,Player 1,Aspect,Player 2,Aspect,Villain,Difficulty,Result,Notes"
    reordered = "Player 1,Date,Aspect,Player 2,Aspect,Villain,Difficulty,Modulers,Result,Notes"
    renamed = "Date,Player 1,Aspect,Player 2,Aspect,Villain,Difficulty,Modular,Result,Notes"

    for header <- [missing, reordered, renamed] do
      assert CsvParser.parse(csv([header, @data])) == expected
    end
  end

  test "strips a leading byte order mark" do
    assert {:ok, [%{row: 2, fields: %{hero: "Spider-Man"}}]} =
             CsvParser.parse("\uFEFF" <> csv([@header, @data]))
  end

  test "accepts CRLF line endings" do
    assert {:ok, [%{fields: %{notes: "Close one"}}]} =
             CsvParser.parse(String.replace(csv([@header, @data]), "\n", "\r\n"))
  end

  test "keeps a quoted comma inside a field" do
    line = ~s(2026-01-01,Spider-Man,,,,Rhino,,,W,"won, barely")

    assert {:ok, [%{fields: %{notes: "won, barely"}}]} = CsvParser.parse(csv([@header, line]))
  end

  test "reads a doubled quote inside a quoted field" do
    line = ~s(2026-01-01,Spider-Man,,,,Rhino,,,W,"say ""hi""")

    assert {:ok, [%{fields: %{notes: ~s(say "hi")}}]} = CsvParser.parse(csv([@header, line]))
  end

  test "counts an embedded newline inside a quoted field as one row" do
    line = ~s(2026-01-01,Spider-Man,,,,Rhino,,,W,"first\nsecond")

    assert {:ok, [%{row: 2, fields: %{notes: "first\nsecond"}}, %{row: 3}]} =
             CsvParser.parse(csv([@header, line, @data]))
  end

  test "drops blank lines without consuming a row number" do
    assert {:ok, [%{row: 2}, %{row: 3}]} =
             CsvParser.parse(csv(["", @header, "", @data, "   ", "", @data, ""]))
  end

  test "returns no data rows for a header only file" do
    assert CsvParser.parse(csv([@header])) == {:error, "No data rows found."}
  end

  test "returns an error for malformed CSV" do
    assert {:error, "Could not read the CSV: " <> _} =
             CsvParser.parse(csv([@header, ~s(2026-01-01,"Spider-Man,,,,,,,W,)]))
  end

  test "turns blank fields into nil" do
    line = "2026-01-01,Spider-Man,   ,,,Rhino,,,,"

    assert {:ok, [%{fields: fields}]} = CsvParser.parse(csv([@header, line]))
    assert fields.aspect == nil
    assert fields.hero2 == nil
    assert fields.result == nil
    assert fields.notes == nil
  end
end
