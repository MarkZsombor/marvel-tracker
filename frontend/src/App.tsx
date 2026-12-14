import { useEffect, useState } from 'react'
import './App.css'
import ImportView from './ImportView'

type Game = {
  id: string
  hero: string
  hero2: string | null
  aspect: string | null
  aspect2: string | null
  scenario: string
  modularSets: string | null
  difficulty: string | null
  notes: string | null
  won: boolean | null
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

const GAMES_QUERY =
  '{ games { id hero hero2 aspect aspect2 scenario modularSets difficulty notes won } }'

const CREATE_GAME_MUTATION = `mutation($hero: String!, $scenario: String!, $won: Boolean, $hero2: String, $aspect: String, $aspect2: String, $modularSets: String, $difficulty: String, $notes: String) {
  createGame(hero: $hero, scenario: $scenario, won: $won, hero2: $hero2, aspect: $aspect, aspect2: $aspect2, modularSets: $modularSets, difficulty: $difficulty, notes: $notes) { id }
}`

export default function App() {
  const [games, setGames] = useState<Game[]>([])
  const [hero, setHero] = useState('')
  const [hero2, setHero2] = useState('')
  const [aspect, setAspect] = useState('')
  const [aspect2, setAspect2] = useState('')
  const [scenario, setScenario] = useState('')
  const [modularSets, setModularSets] = useState('')
  const [difficulty, setDifficulty] = useState('')
  const [notes, setNotes] = useState('')
  const [won, setWon] = useState<boolean | null>(null)
  const [error, setError] = useState<string | null>(null)
  const [view, setView] = useState<'games' | 'import'>('games')

  const load = () =>
    graphql<{ games: Game[] }>(GAMES_QUERY)
      .then((d) => setGames(d.games))
      .catch((e: Error) => setError(e.message))

  useEffect(() => {
    load()
  }, [])

  async function addGame(e: React.FormEvent) {
    e.preventDefault()
    const variables: Record<string, unknown> = {
      hero,
      scenario,
      hero2,
      aspect,
      aspect2,
      modularSets,
      difficulty,
      notes,
    }
    if (won !== null) variables.won = won
    try {
      await graphql(CREATE_GAME_MUTATION, variables)
      setHero('')
      setHero2('')
      setAspect('')
      setAspect2('')
      setScenario('')
      setModularSets('')
      setDifficulty('')
      setNotes('')
      setWon(null)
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

      <nav>
        <button onClick={() => setView('games')} disabled={view === 'games'}>
          Games
        </button>
        <button onClick={() => setView('import')} disabled={view === 'import'}>
          Import
        </button>
      </nav>

      {view === 'import' && <ImportView onImported={load} />}

      {view === 'games' && (
        <>
      <form onSubmit={addGame}>
        <input placeholder="Hero" value={hero} onChange={(e) => setHero(e.target.value)} />
        <input placeholder="Aspect" value={aspect} onChange={(e) => setAspect(e.target.value)} />
        <input placeholder="Hero 2" value={hero2} onChange={(e) => setHero2(e.target.value)} />
        <input placeholder="Aspect 2" value={aspect2} onChange={(e) => setAspect2(e.target.value)} />
        <input placeholder="Scenario" value={scenario} onChange={(e) => setScenario(e.target.value)} />
        <input placeholder="Modular sets" value={modularSets} onChange={(e) => setModularSets(e.target.value)} />
        <input placeholder="Difficulty" value={difficulty} onChange={(e) => setDifficulty(e.target.value)} />
        <input placeholder="Notes" value={notes} onChange={(e) => setNotes(e.target.value)} />
        <label>
          <input type="radio" name="won" checked={won === true} onChange={() => setWon(true)} /> Won
        </label>
        <label>
          <input type="radio" name="won" checked={won === false} onChange={() => setWon(false)} /> Lost
        </label>
        <button type="submit">Add game</button>
      </form>

      {error && <p className="error">{error}</p>}

      <table>
        <thead>
          <tr>
            <th>Hero</th>
            <th>Aspect</th>
            <th>Hero 2</th>
            <th>Aspect 2</th>
            <th>Scenario</th>
            <th>Modular sets</th>
            <th>Difficulty</th>
            <th>Notes</th>
            <th>Result</th>
            <th />
          </tr>
        </thead>
        <tbody>
          {games.map((g) => (
            <tr key={g.id}>
              <td>{g.hero}</td>
              <td>{g.aspect}</td>
              <td>{g.hero2}</td>
              <td>{g.aspect2}</td>
              <td>{g.scenario}</td>
              <td>{g.modularSets}</td>
              <td>{g.difficulty}</td>
              <td>{g.notes}</td>
              <td>{g.won === null ? 'Not recorded' : g.won ? 'Won' : 'Lost'}</td>
              <td>
                <button onClick={() => removeGame(g.id)}>Delete</button>
              </td>
            </tr>
          ))}
        </tbody>
      </table>
        </>
      )}
    </main>
  )
}
