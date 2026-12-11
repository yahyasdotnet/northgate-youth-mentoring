import { fmt, plural } from './summary.js';

function Badge({ tone, children }) {
  return <span className={`badge ${tone || ''}`}>{children}</span>;
}

function Section({ title, children }) {
  return (
    <section>
      <h3>{title}</h3>
      {children}
    </section>
  );
}

export default function YouthSummary({ s }) {
  if (!s.isYouth) {
    return (
      <article className="card">
        <h2>Youth Summary: {s.name}</h2>
        <p className="weak">This summary is for youth records.</p>
      </article>
    );
  }
  return (
    <article className="card">
      <h2>Youth Summary: {s.name}</h2>

      <Section title="Household & guardians">
        <p>{s.household}</p>
        {s.guardians.length > 0 ? (
          <ul>
            {s.guardians.map((g) => (
              <li key={g.name}>
                {g.name} <span className="weak">({g.role}) {g.phone}</span>
              </li>
            ))}
          </ul>
        ) : (
          <p className="weak">No guardian on file</p>
        )}
      </Section>

      <Section title="Programs">
        {s.enrollments.length > 0 ? (
          <ul>
            {s.enrollments.map((e) => (
              <li key={e.program}>
                {e.program}{' '}
                <Badge tone={e.status === 'Active' ? 'success' : e.status === 'Waiting' ? 'warning' : ''}>{e.status}</Badge>{' '}
                <span className="weak">since {fmt(e.since)}</span>
              </li>
            ))}
          </ul>
        ) : (
          <p className="weak">No enrollments</p>
        )}
      </Section>

      {s.showMentoring && (
        <Section title="Mentoring">
          {s.mentor ? (
            <>
              <p>
                Mentor: <strong>{s.mentor}</strong>
              </p>
              <p>
                Last meeting:{' '}
                {s.lastMeeting ? `${fmt(s.lastMeeting.date)} (${plural(s.lastMeeting.daysAgo)} ago)` : 'No meetings logged yet'}
              </p>
              {s.overdue && (
                <Badge tone="warning">
                  {s.lastMeeting ? `No meeting in ${plural(s.lastMeeting.daysAgo)}` : 'No meetings logged'}
                </Badge>
              )}
              {s.meetings.length > 0 && (
                <ul>
                  {s.meetings.map((m) => (
                    <li key={m.daysAgo}>
                      {fmt(m.date)} <span className="weak">{m.minutes} min · {s.mentor}</span>
                    </li>
                  ))}
                </ul>
              )}
            </>
          ) : s.waiting ? (
            <>
              <Badge tone="warning">Waiting for a mentor</Badge>
              <p>
                Waiting since {fmt(s.waitingSince)} ({plural(s.waitingDays)})
              </p>
            </>
          ) : (
            <p className="weak">No current mentor</p>
          )}
        </Section>
      )}

      {s.showAttendance && (
        <Section title="Study Hall this term">
          <p>{s.registeredStudyHall ? 'Registered' : <span className="weak">Drop-in, not registered</span>}</p>
          <p>
            {s.visits} of {s.saturdaysSoFar} Saturdays this term
          </p>
          {s.cameLastSaturday ? (
            <Badge tone="success">Came last Saturday ({fmt(s.lastSaturday)})</Badge>
          ) : (
            <Badge>Not seen last Saturday ({fmt(s.lastSaturday)})</Badge>
          )}
        </Section>
      )}
    </article>
  );
}
