import { supabase, type LeadExecution } from '../lib/supabase';

export const dynamic = 'force-dynamic';

const companyName = process.env.NEXT_PUBLIC_COMPANY_NAME ?? 'Lead Agent';

async function getLeads(): Promise<LeadExecution[]> {
  const since = new Date(Date.now() - 30 * 24 * 60 * 60 * 1000).toISOString();
  const { data, error } = await supabase
    .from('lead_executions')
    .select('lead_id,timestamp,source,email,name,company,score,intent,route,scored_by,summary,assigned_rep,response_time_ms,booked')
    .gte('timestamp', since)
    .order('timestamp', { ascending: false })
    .limit(1000);
  if (error) throw new Error(error.message);
  return (data ?? []) as LeadExecution[];
}

function pct(part: number, whole: number): string {
  return whole === 0 ? '—' : `${Math.round((part / whole) * 100)}%`;
}

export default async function DashboardPage() {
  const leads = await getLeads();
  const hot = leads.filter((l) => l.route === 'HOT');
  const warm = leads.filter((l) => l.route === 'WARM');
  const cold = leads.filter((l) => l.route === 'COLD');
  const booked = leads.filter((l) => l.booked);
  const times = leads.map((l) => l.response_time_ms ?? 0).filter((n) => n > 0);
  const avgSeconds = times.length ? Math.round(times.reduce((a, b) => a + b, 0) / times.length / 1000) : 0;
  const fallbacks = leads.filter((l) => l.scored_by === 'rules_fallback').length;
  const bySource = leads.reduce<Record<string, number>>((acc, l) => {
    const k = l.source ?? 'unknown';
    acc[k] = (acc[k] ?? 0) + 1;
    return acc;
  }, {});

  const card: React.CSSProperties = { background: '#121c30', border: '1px solid #223254', borderRadius: 12, padding: 16 };
  const label: React.CSSProperties = { fontSize: 12, letterSpacing: 1, textTransform: 'uppercase', color: '#8fa3c4' };
  const value: React.CSSProperties = { fontSize: 30, fontWeight: 700, marginTop: 6 };

  return (
    <main style={{ maxWidth: 1100, margin: '0 auto', padding: 24 }}>
      <h1 style={{ margin: '8px 0 4px' }}>{companyName} — Lead Agent Dashboard</h1>
      <p style={{ color: '#8fa3c4', marginTop: 0 }}>Last 30 days · {leads.length} leads processed by the AI agent</p>

      <section style={{ display: 'grid', gridTemplateColumns: 'repeat(auto-fit, minmax(180px, 1fr))', gap: 12 }}>
        <div style={card}><div style={label}>Total leads</div><div style={value}>{leads.length}</div></div>
        <div style={card}><div style={label}>Hot (≥70)</div><div style={{ ...value, color: '#ff7a59' }}>{hot.length}</div><div>{pct(hot.length, leads.length)} of leads</div></div>
        <div style={card}><div style={label}>Warm / Cold</div><div style={value}>{warm.length} / {cold.length}</div></div>
        <div style={card}><div style={label}>Booked</div><div style={{ ...value, color: '#3ddc97' }}>{booked.length}</div><div>{pct(booked.length, hot.length)} of hot leads</div></div>
        <div style={card}><div style={label}>Avg AI response</div><div style={value}>{avgSeconds}s</div><div>target &lt; 60s</div></div>
        <div style={card}><div style={label}>Fallback scorings</div><div style={value}>{fallbacks}</div><div>{pct(fallbacks, leads.length)} (healthy &lt; 2%)</div></div>
      </section>

      <section style={{ ...card, marginTop: 16 }}>
        <div style={label}>Leads by source</div>
        <ul style={{ margin: '10px 0 0', paddingLeft: 18 }}>
          {Object.entries(bySource).map(([source, count]) => (
            <li key={source}>{source}: {count}</li>
          ))}
        </ul>
      </section>

      <section style={{ ...card, marginTop: 16, overflowX: 'auto' }}>
        <div style={label}>Latest hot leads</div>
        <table style={{ width: '100%', borderCollapse: 'collapse', marginTop: 10, fontSize: 14 }}>
          <thead>
            <tr style={{ textAlign: 'left', color: '#8fa3c4' }}>
              <th style={{ padding: 6 }}>When</th><th style={{ padding: 6 }}>Lead</th><th style={{ padding: 6 }}>Score</th>
              <th style={{ padding: 6 }}>Summary</th><th style={{ padding: 6 }}>Rep</th><th style={{ padding: 6 }}>Booked</th>
            </tr>
          </thead>
          <tbody>
            {hot.slice(0, 15).map((l) => (
              <tr key={l.lead_id} style={{ borderTop: '1px solid #223254' }}>
                <td style={{ padding: 6 }}>{new Date(l.timestamp).toLocaleString()}</td>
                <td style={{ padding: 6 }}>{l.name ?? '—'}{l.company ? ` · ${l.company}` : ''}</td>
                <td style={{ padding: 6 }}>{l.score ?? '—'}</td>
                <td style={{ padding: 6 }}>{l.summary ?? '—'}</td>
                <td style={{ padding: 6 }}>{l.assigned_rep ?? '—'}</td>
                <td style={{ padding: 6 }}>{l.booked ? 'Yes' : 'No'}</td>
              </tr>
            ))}
          </tbody>
        </table>
        {hot.length === 0 && <p style={{ color: '#8fa3c4' }}>No hot leads in the last 30 days yet.</p>}
      </section>
    </main>
  );
}
