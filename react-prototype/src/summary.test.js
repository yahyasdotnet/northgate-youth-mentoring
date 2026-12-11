import { describe, expect, it } from 'vitest';
import data from './mockData.json';
import { buildSummary } from './summary.js';

const summaryFor = (id) => buildSummary(data.people.find((p) => p.id === id), data);

describe('buildSummary', () => {
  it('shows a mentor record as not a youth', () => {
    expect(summaryFor('m-marcus').isYouth).toBe(false);
  });
  it('drop-in with no enrollments still counts Saturdays and is not registered', () => {
    const s = summaryFor('p-dev');
    expect(s.registeredStudyHall).toBe(false);
    expect(s.showAttendance).toBe(true);
    expect(s.visits).toBe(4);
    expect(s.saturdaysSoFar).toBeGreaterThan(0);
    expect(s.showMentoring).toBe(false);
  });
  it('flags a stale match after 21 days and a recent one not', () => {
    expect(summaryFor('p-theo').overdue).toBe(true);
    expect(summaryFor('p-ava').overdue).toBe(false);
  });
  it('waiting youth has no mentor and a waiting-since date', () => {
    const s = summaryFor('p-noor');
    expect(s.waiting).toBe(true);
    expect(s.waitingDays).toBe(38);
  });
  it('closed One-to-One enrollment hides Mentoring', () => {
    expect(summaryFor('p-jo').showMentoring).toBe(false);
  });
  it('same-name youth keep separate households', () => {
    expect(summaryFor('p-sam-elm').household).toBe('Ortiz (Elm Rd)');
    expect(summaryFor('p-sam-birch').household).toBe('Ortiz (Birch St)');
  });
});
