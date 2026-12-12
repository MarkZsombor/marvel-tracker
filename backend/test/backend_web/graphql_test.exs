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

  test "createGame rejects a missing hero", %{conn: conn} do
    %{"errors" => [error]} =
      gql(conn, ~s|mutation { createGame(hero: "", scenario: "Rhino") { id } }|)

    assert error["message"] =~ "hero"
  end
end
