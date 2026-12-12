import { useEffect, useState } from 'react'
import './App.css'

type Game = {
  id: string
  hero: string
  scenario: string
  won: boolean
}

async function graphql<T>(query: string, variables: Record<string, unknown> = {}): Promise<T> {
  const res = await fetch('/api/graphql', {
    method: 'POST',
    headers: { 'content-type': 'application/json' },
    body: JSON.stringify({ query, variables }),
  })
  const { data, errors } = await res.json()
  if (errors) throw new Error(errors[0].message)
  return data as T
}

const GAMES_QUERY = '{ games { id hero scenario won } }'

export default function App() {
  const [games, setGames] = useState<Game[]>([])
  const [hero, setHero] = useState('')
  const [scenario, setScenario] = useState('')
  const [won, setWon] = useState(false)
  const [error, setError] = useState<string | null>(null)

  const load = () =>
    graphql<{ games: Game[] }>(GAMES_QUERY)
      .then((d) => setGames(d.games))
      .catch((e: Error) => setError(e.message))

  useEffect(() => {
    load()
  }, [])

  async function addGame(e: React.FormEvent) {
    e.preventDefault()
    try {
      await graphql(
        'mutation($hero: String!, $scenario: String!, $won: Boolean) { createGame(hero: $hero, scenario: $scenario, won: $won) { id } }',
        { hero, scenario, won },
      )
      setHero('')
      setScenario('')
      setWon(false)
      setError(null)
      await load()
    } catch (e) {
      setError((e as Error).message)
    }
  }

  async function removeGame(id: string) {
    try {
      await graphql('mutation($id: ID!) { deleteGame(id: $id) }', { id })
      await load()
    } catch (e) {
      setError((e as Error).message)
    }
  }

  return (
    <main>
      <h1>Marvel Champions Game Tracker</h1>

      <form onSubmit={addGame}>
        <input placeholder="Hero" value={hero} onChange={(e) => setHero(e.target.value)} />
        <input placeholder="Scenario" value={scenario} onChange={(e) => setScenario(e.target.value)} />
        <label>
          <input type="checkbox" checked={won} onChange={(e) => setWon(e.target.checked)} /> Won
        </label>
        <button type="submit">Add game</button>
      </form>

      {error && <p className="error">{error}</p>}

      <table>
        <thead>
          <tr>
            <th>Hero</th>
            <th>Scenario</th>
            <th>Result</th>
            <th />
          </tr>
        </thead>
        <tbody>
          {games.map((g) => (
            <tr key={g.id}>
              <td>{g.hero}</td>
              <td>{g.scenario}</td>
              <td>{g.won ? 'Won' : 'Lost'}</td>
              <td>
                <button onClick={() => removeGame(g.id)}>Delete</button>
              </td>
            </tr>
          ))}
        </tbody>
      </table>
    </main>
  )
}
