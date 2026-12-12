defmodule Backend.Games do
  import Ecto.Query

  alias Backend.Repo
  alias Backend.Games.Game

  def list_games do
    Repo.all(from g in Game, order_by: [desc: g.inserted_at])
  end

  def create_game(attrs) do
    %Game{} |> Game.changeset(attrs) |> Repo.insert()
  end

  def delete_game(id) do
    case Repo.get(Game, id) do
      nil -> {:error, :not_found}
      game -> Repo.delete(game)
    end
  end
end
