// Converts Salesforce CSV exports in data/ into react-prototype/src/liveData.json.
// Usage: node scripts/csv-to-mockdata.mjs
// Optional extras: contacts.csv columns AccountId, Account.Name, Phone; data/programs.csv (Name,Term_Start__c).
import fs from 'node:fs';

const DAY = 86400000;
const today = new Date(new Date().getFullYear(), new Date().getMonth(), new Date().getDate());
const toDate = (s) => { const [y, m, d] = s.split('-').map(Number); return new Date(y, m - 1, d); };
const daysAgo = (s) => Math.max(0, Math.round((today - toDate(s)) / DAY));

function parseCsv(text) {
  const rows = []; let row = [], f = '', q = false;
  for (let i = 0; i < text.length; i++) {
    const c = text[i];
    if (q) { if (c === '"') { if (text[i + 1] === '"') { f += '"'; i++; } else q = false; } else f += c; }
    else if (c === '"') q = true;
    else if (c === ',') { row.push(f); f = ''; }
    else if (c === '\n' || c === '\r') { if (c === '\r' && text[i + 1] === '\n') i++; row.push(f); rows.push(row); row = []; f = ''; }
    else f += c;
  }
  if (f || row.length) { row.push(f); rows.push(row); }
  const [head, ...body] = rows.filter((r) => r.some((x) => x !== ''));
  return body.map((r) => Object.fromEntries(head.map((h, i) => [h, r[i] ?? ''])));
}
const read = (n, optional) => {
  const p = `data/${n}.csv`;
  if (!fs.existsSync(p)) { if (optional) return null; throw new Error(`missing ${p}`); }
  return parseCsv(fs.readFileSync(p, 'utf8'));
};

const contacts = read('contacts'), matches = read('matches'), enrollments = read('enrollments');
const meetings = read('meetings'), attendance = read('attendance'), programs = read('programs', true);

const lastSat = new Date(today.getTime() - ((today.getDay() + 1) % 7) * DAY);
const roles = (c) => c.Role__c.split(';').filter(Boolean);
const name = (c) => `${c.FirstName} ${c.LastName}`.trim();
const hasAccount = contacts.length && 'AccountId' in contacts[0];

const people = contacts.map((c) => {
  const r = roles(c);
  const p = { id: c.Id, name: name(c), roles: r };
  if (r.includes('Mentor')) p.backgroundCheck = c.Background_Check_Status__c || 'Not Started';
  if (r.includes('Youth')) {
    p.household = hasAccount ? c['Account.Name'] || null : null;
    p.guardians = hasAccount && c.AccountId
      ? contacts.filter((g) => g.AccountId === c.AccountId && g.Id !== c.Id && roles(g).includes('Guardian'))
          .map((g) => ({ name: name(g), phone: g.Phone || '', role: 'Guardian' }))
      : [];
    p.enrollments = enrollments.filter((e) => e.Youth__c === c.Id)
      .map((e) => ({ program: e['Program__r.Name'], status: e.Status__c, sinceDaysAgo: daysAgo(e.Enrollment_Date__c) }));
    p.studyHallWeeksAgo = attendance.filter((a) => a.Youth__c === c.Id)
      .map((a) => Math.round((lastSat - toDate(a.Attendance_Date__c)) / (7 * DAY)))
      .filter((w) => w >= 0);
  }
  return p;
});

const out = {
  termStartDaysAgo: programs?.length
    ? Math.max(...programs.filter((p) => p.Term_Start__c).map((p) => daysAgo(p.Term_Start__c)))
    : 84,
  people,
  matches: matches.map((m) => ({
    id: m.Id, mentorId: m.Mentor__c, youthId: m.Youth__c, status: m.Status__c,
    meetings: meetings.filter((x) => x.Match__c === m.Id)
      .map((x) => ({ daysAgo: daysAgo(x.Meeting_Date__c), minutes: Number(x.Duration_Minutes__c) || 0 })),
  })),
};
fs.writeFileSync('react-prototype/src/liveData.json', JSON.stringify(out, null, 2));
console.log(`people ${people.length}, matches ${out.matches.length}, termStartDaysAgo ${out.termStartDaysAgo}${hasAccount ? '' : ' (no household/guardian data)'}`);
