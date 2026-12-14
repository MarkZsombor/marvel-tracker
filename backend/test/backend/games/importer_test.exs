defmodule Backend.Games.ImporterTest do
  use Backend.DataCase, async: true

  import Ecto.Query

  alias Backend.Games.Game
  alias Backend.Games.Importer
  alias Backend.Repo

  @fields %{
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

  defp row(overrides \\ %{}, n \\ 2) do
    %{row: n, fields: Map.merge(@fields, overrides)}
  end

  defp save_game(attrs) do
    %Game{}
    |> Game.changeset(
      Map.merge(
        %{
          hero: "Spider-Man",
          scenario: "Rhino",
          won: true,
          aspect: "Leadership",
          hero2: "Ms. Marvel",
          aspect2: "Aggression",
          difficulty: "Expert",
          modular_sets: "Standard"
        },
        attrs
      )
    )
    |> Repo.insert!()
  end

  defp run_import(rows, opts \\ []) do
    {:ok, result} = Importer.import_rows(rows, opts)
    result
  end

  test "imports a valid row with its mapped fields" do
    assert %{imported: 1, skipped_duplicates: 0, errors: []} = run_import([row()])

    assert [
             %Game{
               hero: "Spider-Man",
               aspect: "Leadership",
               scenario: "Rhino",
               won: true,
               notes: "Close one"
             }
           ] =
             Repo.all(Game)
  end

  test "reports a blank Player 1 as a bad row" do
    assert %{imported: 0, errors: [%{row: 2, reason: "Player 1 can't be blank"}]} =
             run_import([row(%{hero: nil})])
  end

  test "reports a blank Villain as a bad row" do
    assert %{imported: 0, errors: [%{row: 2, reason: "Villain can't be blank"}]} =
             run_import([row(%{scenario: nil})])
  end

  test "accepts Result W or L in any case and with spaces" do
    rows = [row(%{result: "w"}, 2), row(%{result: " W "}, 3), row(%{result: "l"}, 4)]

    assert %{imported: 3, errors: []} = run_import(rows)
    assert Repo.one(from g in Game, where: g.won == true, select: count()) == 2
    assert Repo.one(from g in Game, where: g.won == false, select: count()) == 1
  end

  test "reports a Result that is not W or L as a bad row" do
    rows = [row(%{result: "X"}, 2), row(%{result: nil}, 3)]

    assert %{
             imported: 0,
             errors: [
               %{row: 2, reason: "Result must be W or L"},
               %{row: 3, reason: "Result must be W or L"}
             ]
           } = run_import(rows)
  end

  test "a bad Result is a bad row even when an existing game matches the other fields" do
    save_game(%{})

    assert %{
             imported: 0,
             skipped_duplicates: 0,
             errors: [%{row: 2, reason: "Result must be W or L"}]
           } =
             run_import([row(%{result: "X"})])
  end

  test "imports a solo game with blank Player 2 and second Aspect" do
    assert %{imported: 1, errors: []} = run_import([row(%{hero2: nil, aspect2: nil})])
  end

  test "reports Aspect 2 without Player 2 as a bad row" do
    assert %{errors: [%{row: 2, reason: "Aspect (second column) requires a second hero"}]} =
             run_import([row(%{hero2: nil})])
  end

  test "skips a row that matches an existing game" do
    save_game(%{})

    assert %{imported: 0, skipped_duplicates: 1, errors: []} = run_import([row()])
  end

  test "two matching existing games skip two of three matching rows" do
    save_game(%{})
    save_game(%{})

    assert %{imported: 1, skipped_duplicates: 2} =
             run_import([row(%{}, 2), row(%{}, 3), row(%{}, 4)])
  end

  test "a blank field matches only a blank field" do
    save_game(%{aspect: "Leadership"})

    assert %{imported: 1, skipped_duplicates: 0} = run_import([row(%{aspect: nil})])
  end

  test "matching ignores surrounding spaces and letter case" do
    save_game(%{hero: "Storm"})

    assert %{imported: 0, skipped_duplicates: 1} = run_import([row(%{hero: " storm "})])
  end

  test "importing the same rows again skips them all" do
    rows = [row(%{}, 2), row(%{hero: "Storm"}, 3)]

    assert %{imported: 2} = run_import(rows)
    assert %{imported: 0, skipped_duplicates: 2, errors: []} = run_import(rows)
  end

  test "two identical rows in one file are both imported" do
    assert %{imported: 2, skipped_duplicates: 0} = run_import([row(%{}, 2), row(%{}, 3)])
  end

  test "an existing game with different modular sets does not match" do
    save_game(%{modular_sets: "Expert"})

    assert %{imported: 1, skipped_duplicates: 0} = run_import([row()])
  end

  test "an existing game with no Result does not match" do
    save_game(%{won: nil})

    assert %{imported: 1, skipped_duplicates: 0} = run_import([row()])
  end

  test "keeps valid rows and reports bad rows by row number" do
    rows = [row(%{}, 2), row(%{hero: nil}, 3), row(%{hero: "Storm"}, 4)]

    assert %{imported: 2, errors: [%{row: 3, reason: "Player 1 can't be blank"}]} =
             run_import(rows)

    assert Repo.aggregate(Game, :count) == 2
  end

  test "rolls back every insert when the database fails" do
    insert = fn changeset ->
      if Ecto.Changeset.get_field(changeset, :hero) == "Boom",
        do: raise("connection lost"),
        else: Repo.insert(changeset)
    end

    assert {:error, message} =
             Importer.import_rows([row(%{}, 2), row(%{hero: "Boom"}, 3)], insert: insert)

    assert message =~ "connection lost"
    assert Repo.aggregate(Game, :count) == 0
  end
end
