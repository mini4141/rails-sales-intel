export interface Contact {
  id: string;
  name: string;
  email: string;
  company: string;
  title: string;
  score: number | null;
  company_size: string | null;
}
export interface SearchResult {
  total: number;
  took_ms: number;
  results: Contact[];
}
export interface Stats {
  contacts: number;
  enriched: number;
  enqueued: number;
  processed: number;
  failed: number;
  busy: number;
}
export interface Import {
  id: string;
  rows: number;
  enriched: number;
  status: string;
}

async function json<T>(res: Response): Promise<T> {
  if (!res.ok) throw new Error(`${res.status} ${res.statusText}`);
  return res.json() as Promise<T>;
}

export const searchContacts = (q: string, minScore: number) =>
  fetch(`/api/contacts?${new URLSearchParams({ q, min_score: String(minScore), size: "50" })}`).then((r) => json<SearchResult>(r));
export const getStats = () => fetch("/api/stats").then((r) => json<Stats>(r));
export const getImport = (id: string) => fetch(`/api/imports/${id}`).then((r) => json<Import>(r));
export const uploadCsv = (file: File) => {
  const body = new FormData();
  body.append("file", file);
  return fetch("/api/imports", { method: "POST", body }).then((r) => json<Import>(r));
};
