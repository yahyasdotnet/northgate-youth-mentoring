import { describe, expect, it } from 'vitest';
import data from './mockData.json';
import { MESSAGES, validateMatch } from './matchRules.js';

const newMatch = (mentorId, youthId, status = 'Active') => ({ mentorId, youthId, status });

describe('validateMatch', () => {
  it('allows a cleared mentor with room and an enrolled youth', () => {
    expect(validateMatch(newMatch('m-elena', 'p-lena'), data)).toEqual([]);
  });

  it('rejects a mentor whose background check is not Cleared', () => {
    expect(validateMatch(newMatch('m-hana', 'p-lena'), data)).toEqual([MESSAGES.notCleared]);
  });

  it('rejects a third match for a mentor already at the limit', () => {
    expect(validateMatch(newMatch('m-marcus', 'p-lena'), data)).toEqual([MESSAGES.limit(2)]);
  });

  it('reports ONLY the duplicate message, even when the mentor is also at the limit', () => {
    expect(validateMatch(newMatch('m-marcus', 'p-ava'), data)).toEqual([MESSAGES.duplicate]);
  });

  it('rejects a youth with no eligible One-to-One enrollment (closed or none)', () => {
    expect(validateMatch(newMatch('m-elena', 'p-jo'), data)).toEqual([MESSAGES.notEnrolled]);
    expect(validateMatch(newMatch('m-elena', 'p-dev'), data)).toEqual([MESSAGES.notEnrolled]);
  });

  it('accepts a Waiting enrollment', () => {
    expect(validateMatch(newMatch('m-elena', 'p-noor'), data)).toEqual([]);
  });

  it('shows each failing rule as its own message', () => {
    expect(validateMatch(newMatch('m-hana', 'p-dev'), data)).toEqual([MESSAGES.notCleared, MESSAGES.notEnrolled]);
  });

  it('allows editing an existing match of a mentor already over the limit', () => {
    const victor = data.matches.find((m) => m.mentorId === 'm-victor');
    expect(data.matches.filter((m) => m.mentorId === 'm-victor' && m.status === 'Active')).toHaveLength(3);
    expect(validateMatch({ ...victor }, data, victor)).toEqual([]);
  });

  it('re-checks an edit that moves the match to another youth', () => {
    const victor = data.matches.find((m) => m.id === 'mt-4');
    // still over the limit once the pair changes
    expect(validateMatch({ ...victor, youthId: 'p-mateo' }, data, victor)).toEqual([MESSAGES.limit(2)]);
  });

  it('does not check matches that are not Active', () => {
    expect(validateMatch(newMatch('m-hana', 'p-dev', 'Ended'), data)).toEqual([]);
  });

  it('requires both mentor and youth', () => {
    expect(validateMatch(newMatch('', 'p-lena'), data)).toEqual([MESSAGES.missingPerson]);
  });
});
