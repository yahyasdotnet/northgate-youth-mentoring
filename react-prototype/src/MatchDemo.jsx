import { useState } from 'react';
import data from './mockData.json';
import { validateMatch } from './matchRules.js';
import { personLabel } from './summary.js';

const mentors = data.people.filter((p) => p.roles.includes('Mentor'));
const youth = data.people.filter((p) => p.roles.includes('Youth'));
const name = (id) => data.people.find((p) => p.id === id)?.name;
const activeCount = (mentorId) => data.matches.filter((m) => m.mentorId === mentorId && m.status === 'Active').length;

export default function MatchDemo() {
  const [mode, setMode] = useState('new'); // new | edit
  const [existingId, setExistingId] = useState(data.matches[0].id);
  const [mentorId, setMentorId] = useState(mentors[0].id);
  const [youthId, setYouthId] = useState(youth[0].id);
  const [status, setStatus] = useState('Active');
  const [result, setResult] = useState(null);

  const original = mode === 'edit' ? data.matches.find((m) => m.id === existingId) : null;

  const pickExisting = (id) => {
    const m = data.matches.find((x) => x.id === id);
    setExistingId(id);
    setMentorId(m.mentorId);
    setYouthId(m.youthId);
    setStatus(m.status);
    setResult(null);
  };
  const switchMode = (next) => {
    setMode(next);
    setResult(null);
    if (next === 'edit') pickExisting(existingId);
  };

  const check = (e) => {
    e.preventDefault();
    const candidate = { id: original?.id, mentorId, youthId, status };
    setResult(validateMatch(candidate, data, original));
  };

  return (
    <article className="card">
      <h2>Match rule demo</h2>
      <p className="weak">Applies the same rules as the Apex handler to the sample data. Nothing is saved.</p>
      <form onSubmit={check}>
        <fieldset>
          <label><input type="radio" checked={mode === 'new'} onChange={() => switchMode('new')} /> New match</label>{' '}
          <label><input type="radio" checked={mode === 'edit'} onChange={() => switchMode('edit')} /> Edit existing match</label>
        </fieldset>

        {mode === 'edit' && (
          <label className="field">
            Existing match
            <select value={existingId} onChange={(e) => pickExisting(e.target.value)}>
              {data.matches.map((m) => (
                <option key={m.id} value={m.id}>
                  {name(m.mentorId)} with {name(m.youthId)} ({m.status})
                </option>
              ))}
            </select>
          </label>
        )}

        <label className="field">
          Mentor
          <select value={mentorId} onChange={(e) => { setMentorId(e.target.value); setResult(null); }}>
            {mentors.map((m) => (
              <option key={m.id} value={m.id}>
                {m.name}: {m.backgroundCheck}, {activeCount(m.id)} active
              </option>
            ))}
          </select>
        </label>
        <label className="field">
          Youth
          <select value={youthId} onChange={(e) => { setYouthId(e.target.value); setResult(null); }}>
            {youth.map((y) => (
              <option key={y.id} value={y.id}>{personLabel(y)}</option>
            ))}
          </select>
        </label>
        <label className="field">
          Status
          <select value={status} onChange={(e) => { setStatus(e.target.value); setResult(null); }}>
            <option>Active</option>
            <option>Ended</option>
          </select>
        </label>
        <button type="submit">Check match</button>
      </form>

      {result && (result.length === 0 ? (
        <p className="result ok">All rules passed. This match would save.</p>
      ) : (
        <ul className="result errors">
          {result.map((msg) => <li key={msg}>{msg}</li>)}
        </ul>
      ))}
    </article>
  );
}
