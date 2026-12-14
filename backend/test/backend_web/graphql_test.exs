defmodule BackendWeb.GraphQLTest do
  use BackendWeb.ConnCase, async: true

  defp gql(conn, query, variables \\ %{}) do
    conn
    |> put_req_header("content-type", "application/json")
    |> post("/api/graphql", %{query: query, variables: variables})
    |> json_response(200)
  end

  test "create, list and delete games", %{conn: conn} do
    create = """
    mutation($hero: String!, $scenario: String!, $won: Boolean) {
      createGame(hero: $hero, scenario: $scenario, won: $won) { id hero scenario won }
    }
    """

    %{"data" => %{"createGame" => game}} =
      gql(conn, create, %{hero: "Spider-Man", scenario: "Rhino", won: true})

    assert game["hero"] == "Spider-Man"
    assert game["won"] == true

    %{"data" => %{"games" => [listed]}} = gql(conn, "{ games { id hero scenario won } }")
    assert listed["id"] == game["id"]

    %{"data" => %{"deleteGame" => true}} =
      gql(conn, "mutation($id: ID!) { deleteGame(id: $id) }", %{id: game["id"]})

    %{"data" => %{"games" => []}} = gql(conn, "{ games { id } }")
  end

  test "createGame stores every new field", %{conn: conn} do
    create = """
    mutation($hero: String!, $scenario: String!, $won: Boolean, $hero2: String, $aspect: String,
             $aspect2: String, $modularSets: String, $difficulty: String, $notes: String) {
      createGame(hero: $hero, scenario: $scenario, won: $won, hero2: $hero2, aspect: $aspect,
                 aspect2: $aspect2, modularSets: $modularSets, difficulty: $difficulty, notes: $notes) {
        hero hero2 aspect aspect2 modularSets difficulty notes won
      }
    }
    """

    %{"data" => %{"createGame" => game}} =
      gql(conn, create, %{
        hero: "Spider-Man",
        scenario: "Rhino",
        won: true,
        hero2: "Ms. Marvel",
        aspect: "Leader",
        aspect2: "Aggression",
        modularSets: "Standard, Expert",
        difficulty: "Expert",
        notes: "Close one"
      })

    assert game == %{
             "hero" => "Spider-Man",
             "hero2" => "Ms. Marvel",
             "aspect" => "Leader",
             "aspect2" => "Aggression",
             "modularSets" => "Standard, Expert",
             "difficulty" => "Expert",
             "notes" => "Close one",
             "won" => true
           }
  end

  test "createGame without won returns null", %{conn: conn} do
    create = ~s|mutation { createGame(hero: "Spider-Man", scenario: "Rhino") { won } }|

    assert %{"data" => %{"createGame" => %{"won" => nil}}} = gql(conn, create)
  end

  test "createGame rejects aspect2 without hero2", %{conn: conn} do
    create =
      ~s|mutation { createGame(hero: "Spider-Man", scenario: "Rhino", aspect2: "Leader") { id } }|

    assert %{"errors" => [error]} = gql(conn, create)
    assert error["message"] == "aspect2 requires a second hero"
  end

  test "createGame rejects a missing hero", %{conn: conn} do
    %{"errors" => [error]} =
      gql(conn, ~s|mutation { createGame(hero: "", scenario: "Rhino") { id } }|)

    assert error["message"] =~ "hero"
  end

  @import_mutation """
  mutation($csv: String!) {
    importGames(csv: $csv) { imported skippedDuplicates errors { row reason } fileError }
  }
  """
  @csv_header "Date,Player 1,Aspect,Player 2,Aspect,Villain,Difficulty,Modulers,Result,Notes"
  @valid_line "2026-01-01,Spider-Man,Leadership,Ms. Marvel,Aggression,Rhino,Expert,Standard,W,Close one"

  test "importGames returns counts and bad rows by row number", %{conn: conn} do
    bad_line = Enum.join(["2026-01-02", "Storm", "", "", "", "", "", "", "W", ""], ",")
    csv = Enum.join([@csv_header, @valid_line, bad_line], "\n")

    assert %{"data" => %{"importGames" => result}} =
             gql(conn, @import_mutation, %{csv: csv})

    assert result == %{
             "imported" => 1,
             "skippedDuplicates" => 0,
             "errors" => [%{"row" => 3, "reason" => "Villain can't be blank"}],
             "fileError" => nil
           }
  end

  test "importGames returns a header error as fileError, not as GraphQL errors", %{conn: conn} do
    body = gql(conn, @import_mutation, %{csv: "Name,Other\n" <> @valid_line})

    refute Map.has_key?(body, "errors")
    assert body["data"]["importGames"]["fileError"] =~ "Header must be: Date, Player 1"
    assert body["data"]["importGames"]["imported"] == 0
  end

  test "importGames returns a header-only file as fileError", %{conn: conn} do
    assert %{"data" => %{"importGames" => %{"fileError" => "No data rows found."}}} =
             gql(conn, @import_mutation, %{csv: @csv_header})
  end

  test "importGames rejects text over 100,000 bytes before parsing", %{conn: conn} do
    csv = String.duplicate("x", 100_001)

    assert %{"data" => %{"importGames" => result}} = gql(conn, @import_mutation, %{csv: csv})
    assert result["fileError"] == "CSV is larger than 100,000 bytes."
    assert result["imported"] == 0
  end

  test "importGames returns a GraphQL error and saves nothing on a database failure", %{
    conn: conn
  } do
    bad_line =
      Enum.join(["2026-01-02", "Storm", "", "", "", "Rhino", "", "", "W", "bad\0note"], ",")

    csv = Enum.join([@csv_header, @valid_line, bad_line], "\n")

    assert %{"errors" => [error]} = gql(conn, @import_mutation, %{csv: csv})
    assert error["message"] =~ "Import failed, nothing was saved"
    assert Backend.Repo.aggregate(Backend.Games.Game, :count) == 0
  end
end
