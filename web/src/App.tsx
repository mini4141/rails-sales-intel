import { FormEvent, useCallback, useEffect, useState } from "react";
import { Import, SearchResult, Stats, getImport, getStats, searchContacts, uploadCsv } from "./api";

const initial = new URLSearchParams(window.location.search);

export default function App() {
  const [q, setQ] = useState(initial.get("q") ?? "");
  const [minScore, setMinScore] = useState(Number(initial.get("min_score") ?? 0));
  const [result, setResult] = useState<SearchResult | null>(null);
  const [stats, setStats] = useState<Stats | null>(null);
  const [imp, setImp] = useState<Import | null>(null);
  const [error, setError] = useState("");

  const search = useCallback(() => {
    searchContacts(q, minScore).then(setResult).catch((e: Error) => setError(e.message));
  }, [q, minScore]);

  useEffect(search, [minScore]); // eslint-disable-line react-hooks/exhaustive-deps
  useEffect(() => {
    const tick = () => getStats().then(setStats).catch(() => undefined);
    tick();
    const t = setInterval(tick, 2000);
    return () => clearInterval(t);
  }, []);
  useEffect(() => {
    if (!imp || imp.status === "done") return;
    const t = setInterval(() => getImport(imp.id).then(setImp), 1000);
    return () => clearInterval(t);
  }, [imp]);

  const onSubmit = (e: FormEvent) => {
    e.preventDefault();
    setError("");
    search();
  };
  const onUpload = (file?: File) => file && uploadCsv(file).then(setImp).catch((e: Error) => setError(e.message));

  return (
    <main>
      <header>
        <h1>Sales Intel</h1>
        {stats && (
          <dl className="stats" aria-label="stats">
            <div><dt>Contacts</dt><dd>{stats.contacts}</dd></div>
            <div><dt>Enriched</dt><dd>{stats.enriched}</dd></div>
            <div><dt>Queued jobs</dt><dd>{stats.enqueued}</dd></div>
            <div><dt>Processed</dt><dd>{stats.processed}</dd></div>
          </dl>
        )}
      </header>

      <section className="toolbar">
        <form onSubmit={onSubmit} role="search">
          <input aria-label="Search" placeholder="Search company, name or title" value={q} onChange={(e) => setQ(e.target.value)} />
          <label>
            Min score <strong>{minScore}</strong>
            <input aria-label="Minimum score" type="range" min={0} max={100} step={5} value={minScore}
              onChange={(e) => setMinScore(Number(e.target.value))} />
          </label>
          <button type="submit">Search</button>
        </form>
        <label className="upload">
          Import CSV
          <input aria-label="Import CSV" type="file" accept=".csv,text/csv" onChange={(e) => onUpload(e.target.files?.[0])} />
        </label>
      </section>

      {imp && (
        <p className="import" aria-label="import status">
          Import {imp.id.slice(-6)}: {imp.status}, {imp.enriched} / {imp.rows} enriched
        </p>
      )}
      {error && <p className="error">{error}</p>}

      {result && (
        <>
          <p className="summary">{result.total} contacts, {result.took_ms} ms in Elasticsearch</p>
          <table aria-label="results">
            <thead>
              <tr><th>Name</th><th>Title</th><th>Company</th><th>Size</th><th>Email</th><th>Score</th></tr>
            </thead>
            <tbody>
              {result.results.map((c) => (
                <tr key={c.id}>
                  <td>{c.name}</td><td>{c.title}</td><td>{c.company}</td><td>{c.company_size ?? "-"}</td><td>{c.email}</td>
                  <td><span className="score" style={{ ["--s" as string]: c.score ?? 0 }}>{c.score ?? "-"}</span></td>
                </tr>
              ))}
            </tbody>
          </table>
        </>
      )}
    </main>
  );
}
