import { useState } from 'react';
import data from './mockData.json';
import { buildSummary, personLabel } from './summary.js';
import YouthSummary from './YouthSummary.jsx';
import MatchDemo from './MatchDemo.jsx';

export default function App() {
  const [tab, setTab] = useState('summary');
  const [selectedId, setSelectedId] = useState(data.people[0].id);
  const person = data.people.find((p) => p.id === selectedId);

  return (
    <main>
      <nav className="tabs" role="tablist">
        <button role="tab" aria-selected={tab === 'summary'} onClick={() => setTab('summary')}>Youth summary</button>
        <button role="tab" aria-selected={tab === 'rules'} onClick={() => setTab('rules')}>Match rule demo</button>
      </nav>

      {tab === 'summary' ? (
        <>
          <label className="picker">
            Record (sample data){' '}
            <select value={selectedId} onChange={(e) => setSelectedId(e.target.value)}>
              {data.people.map((p) => (
                <option key={p.id} value={p.id}>{personLabel(p)}</option>
              ))}
            </select>
          </label>
          <YouthSummary s={buildSummary(person, data)} />
        </>
      ) : (
        <MatchDemo />
      )}
    </main>
  );
}
