import { LightningElement, api, wire } from 'lwc';
import getSummary from '@salesforce/apex/YouthSummaryController.getSummary';

// Dates arrive as YYYY-MM-DD; format in UTC so no timezone shifts them a day
const fmt = (iso) =>
    iso ? new Date(iso + 'T00:00:00Z').toLocaleDateString(undefined, { year: 'numeric', month: 'short', day: 'numeric', timeZone: 'UTC' }) : '';
const days = (n) => (n === 1 ? '1 day' : n + ' days');

export default class YouthSummary extends LightningElement {
    @api recordId;
    summary;
    error;

    @wire(getSummary, { contactId: '$recordId' })
    wiredSummary({ data, error }) {
        if (data) {
            this.summary = this.decorate(data);
            this.error = undefined;
        } else if (error) {
            this.summary = undefined;
            this.error = (error.body && error.body.message) || 'The summary could not be loaded.';
        }
    }

    decorate(d) {
        const guardians = d.guardians.map((g, i) => ({ key: 'g' + i, name: g.name, phone: g.phone }));
        const enrollments = d.enrollments.map((e, i) => ({
            key: 'e' + i,
            program: e.program,
            status: e.status,
            since: fmt(e.enrolledOn),
            badge: 'slds-badge ' + (e.status === 'Active' ? 'slds-theme_success' : e.status === 'Waiting' ? 'slds-theme_warning' : '')
        }));
        const meetings = d.meetings.map((m, i) => ({
            key: 'm' + i,
            date: fmt(m.meetingDate),
            detail: [m.minutes ? m.minutes + ' min' : null, m.mentor].filter(Boolean).join(' · ')
        }));
        return {
            isYouth: d.isYouth,
            name: d.youthName,
            household: d.household,
            guardians,
            hasGuardians: guardians.length > 0,
            enrollments,
            hasEnrollments: enrollments.length > 0,
            hasMentor: !!d.mentorName,
            mentorName: d.mentorName,
            lastMeetingText: d.lastMeeting ? fmt(d.lastMeeting) + ' (' + days(d.daysSinceMeeting) + ' ago)' : 'No meetings logged yet',
            overdue: d.meetingOverdue,
            overdueText: d.lastMeeting ? 'No meeting in ' + days(d.daysSinceMeeting) : 'No meetings logged',
            waiting: d.waiting,
            waitingText: 'Waiting since ' + fmt(d.waitingSince) + (d.waitingDays != null ? ' (' + days(d.waitingDays) + ')' : ''),
            meetings,
            hasMeetings: meetings.length > 0,
            showAttendance: d.registeredStudyHall || d.visits > 0,
            registered: d.registeredStudyHall,
            visitsText: d.visits + ' of ' + d.saturdaysSoFar + ' Saturdays this term',
            cameLastSaturday: d.cameLastSaturday,
            lastSaturdayText: fmt(d.lastSaturday)
        };
    }
}
