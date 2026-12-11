// Mirrors MentorMatchTriggerHandler (Apex). One function, pure, no UI.
export const MAX_ACTIVE_MATCHES = 2;
const MENTORING = 'One-to-One Mentoring';

export const MESSAGES = {
  missingPerson: 'An active match requires both a mentor and a youth.',
  duplicate: 'This mentor already has an active match with this youth.',
  notCleared: 'The mentor must have a Cleared background check before an active match.',
  limit: (existing) => `This mentor already has ${existing} active matches. A mentor may have at most ${MAX_ACTIVE_MATCHES}.`,
  notEnrolled: 'The youth must have an Active or Waiting One-to-One Mentoring enrollment.'
};

/**
 * @param candidate { id?, mentorId, youthId, status }  the match being saved
 * @param data      { people, matches }                  current records
 * @param original  the match as it was before an edit, or null for a new match
 * @returns string[] one message per failing rule (empty = allowed)
 */
export function validateMatch(candidate, data, original = null) {
  if (candidate.status !== 'Active') return [];

  // Edit that changes nothing relevant is never re-checked, so existing data
  // (e.g. a mentor already over the limit) can still be edited.
  if (
    original &&
    original.status === 'Active' &&
    original.mentorId === candidate.mentorId &&
    original.youthId === candidate.youthId
  ) {
    return [];
  }

  if (!candidate.mentorId || !candidate.youthId) return [MESSAGES.missingPerson];

  const others = data.matches.filter((m) => m.status === 'Active' && m.id !== candidate.id);

  // Duplicate pair is checked first and is the only message shown.
  if (others.some((m) => m.mentorId === candidate.mentorId && m.youthId === candidate.youthId)) {
    return [MESSAGES.duplicate];
  }

  const errors = [];
  const mentor = data.people.find((p) => p.id === candidate.mentorId);
  if (!mentor || mentor.backgroundCheck !== 'Cleared') errors.push(MESSAGES.notCleared);

  const existing = others.filter((m) => m.mentorId === candidate.mentorId).length;
  if (existing + 1 > MAX_ACTIVE_MATCHES) errors.push(MESSAGES.limit(existing));

  const youth = data.people.find((p) => p.id === candidate.youthId);
  const enrolled = youth?.enrollments?.some(
    (e) => e.program === MENTORING && (e.status === 'Active' || e.status === 'Waiting')
  );
  if (!enrolled) errors.push(MESSAGES.notEnrolled);

  return errors;
}
