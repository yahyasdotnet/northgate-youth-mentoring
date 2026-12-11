// Same rules as YouthSummaryController in the Salesforce package.
const OVERDUE_DAYS = 21;
const DAY = 24 * 60 * 60 * 1000;
const MENTORING = 'One-to-One Mentoring';
const STUDY_HALL = 'Saturday Study Hall';

const startOfToday = () => {
  const d = new Date();
  return new Date(d.getFullYear(), d.getMonth(), d.getDate());
};
const daysAgoDate = (n) => new Date(startOfToday().getTime() - n * DAY);
export const fmt = (d) => d.toLocaleDateString(undefined, { year: 'numeric', month: 'short', day: 'numeric' });
export const plural = (n) => (n === 1 ? '1 day' : `${n} days`);
const sameDay = (a, b) => a.toDateString() === b.toDateString();

function lastSaturday(today) {
  return new Date(today.getTime() - ((today.getDay() + 1) % 7) * DAY);
}

export function personLabel(p) {
  return p.household ? `${p.name}, ${p.household}` : `${p.name} (${p.roles.join(', ')})`;
}

export function buildSummary(person, data) {
  if (!person.roles.includes('Youth')) return { isYouth: false, name: person.name };

  const today = startOfToday();
  const enrollments = person.enrollments.map((e) => ({ ...e, since: daysAgoDate(e.sinceDaysAgo) }));
  const mentoringEnrollment = enrollments.find(
    (e) => e.program === MENTORING && (e.status === 'Active' || e.status === 'Waiting')
  );
  const registeredStudyHall = enrollments.some((e) => e.program === STUDY_HALL && e.status === 'Active');

  const match = data.matches.find((m) => m.youthId === person.id && m.status === 'Active');
  const mentor = match ? data.people.find((p) => p.id === match.mentorId) : null;
  const meetings = match
    ? [...match.meetings].sort((a, b) => a.daysAgo - b.daysAgo).map((m) => ({ ...m, date: daysAgoDate(m.daysAgo) }))
    : [];
  const lastMeeting = meetings[0] || null;
  const waiting = !mentor && mentoringEnrollment?.status === 'Waiting';

  // Saturdays from the first one on/after term start up to and including last Saturday
  const lastSat = lastSaturday(today);
  const termStart = daysAgoDate(data.termStartDaysAgo);
  let saturdaysSoFar = 0;
  for (
    let d = new Date(termStart.getTime() + ((6 - termStart.getDay() + 7) % 7) * DAY);
    d <= lastSat;
    d = new Date(d.getTime() + 7 * DAY)
  ) {
    saturdaysSoFar++;
  }
  const visitDates = person.studyHallWeeksAgo.map((w) => new Date(lastSat.getTime() - w * 7 * DAY));

  return {
    isYouth: true,
    name: person.name,
    household: person.household,
    guardians: person.guardians,
    enrollments,
    // Mentoring section only for kids in One-to-One Mentoring (Active/Waiting) or with a live match
    showMentoring: Boolean(mentor || mentoringEnrollment),
    mentor: mentor ? mentor.name : null,
    meetings,
    lastMeeting,
    overdue: Boolean(mentor) && (!lastMeeting || lastMeeting.daysAgo > OVERDUE_DAYS),
    waiting,
    waitingSince: waiting ? mentoringEnrollment.since : null,
    waitingDays: waiting ? mentoringEnrollment.sinceDaysAgo : null,
    showAttendance: registeredStudyHall || visitDates.length > 0,
    registeredStudyHall,
    visits: visitDates.length,
    saturdaysSoFar,
    lastSaturday: lastSat,
    cameLastSaturday: visitDates.some((d) => sameDay(d, lastSat))
  };
}
