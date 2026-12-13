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
end
