import { useState } from 'react'

type ImportResult = {
  imported: number
  skippedDuplicates: number
  errors: { row: number; reason: string }[]
  fileError: string | null
}

type ImportResponse = {
  data?: { importGames: ImportResult }
  errors?: { message: string }[]
}

const IMPORT_MUTATION = `mutation($csv: String!) {
  importGames(csv: $csv) { imported skippedDuplicates errors { row reason } fileError }
}`

const NOT_UTF8 = 'This file is not valid UTF-8. Save it as UTF-8 and try again.'

async function readUtf8(file: File): Promise<string | null> {
  try {
    return new TextDecoder('utf-8', { fatal: true }).decode(await file.arrayBuffer())
  } catch {
    return null
  }
}

export default function ImportView({ onImported }: { onImported: () => void }) {
  const [file, setFile] = useState<File | null>(null)
  const [busy, setBusy] = useState(false)
  const [result, setResult] = useState<ImportResult | null>(null)
  const [error, setError] = useState<string | null>(null)

  async function submit(e: React.FormEvent) {
    e.preventDefault()
    if (!file) return
    setBusy(true)
    setResult(null)
    setError(null)
    try {
      const csv = await readUtf8(file)
      if (csv === null) {
        setError(NOT_UTF8)
        return
      }
      const res = await fetch('/api/graphql', {
        method: 'POST',
        headers: { 'content-type': 'application/json' },
        body: JSON.stringify({ query: IMPORT_MUTATION, variables: { csv } }),
      })
      const body = (await res.json()) as ImportResponse
      if (body.errors) {
        setError(body.errors[0].message)
      } else if (body.data) {
        setResult(body.data.importGames)
        if (body.data.importGames.imported > 0) onImported()
      }
    } catch (err) {
      setError((err as Error).message)
    } finally {
      setBusy(false)
    }
  }

  return (
    <section>
      <p>The Date column is not stored. The games table has no date field.</p>

      <form onSubmit={submit}>
        <input type="file" accept=".csv" onChange={(e) => setFile(e.target.files?.[0] ?? null)} />
        <button type="submit" disabled={!file || busy}>
          Import file
        </button>
      </form>

      {error && <p className="error">{error}</p>}

      {result && (
        <div>
          <p>Imported: {result.imported}</p>
          <p>Skipped duplicates: {result.skippedDuplicates}</p>
          <p>Bad rows: {result.errors.length}</p>
          {result.fileError && <p className="error">{result.fileError}</p>}
          <ul>
            {result.errors.map((err) => (
              <li key={err.row}>
                Row {err.row}: {err.reason}
              </li>
            ))}
          </ul>
        </div>
      )}
    </section>
  )
}
