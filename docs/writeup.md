# Northgate Youth Mentoring — Case Summary

## Questions and assumptions

- Lakeside must define “youth served”: mentored, Study Hall, or both without double counting.
- Confirm mentor capacity (2 vs. 3 for senior mentors) and whether a two-year background-check expiry applies.
- Decide whether mentors may match with their own child; clarify the 18-year-old who remains matched.
- Two similar-name youth records appear likely to represent one child; deduplication is out of scope. One mentor already has three active matches; this known policy breach is left untouched. Two mentors are marked Active although meetings stopped in June.
- Match start dates were absent from the source sheet; enrollment dates were reused as a temporary proxy. Guardians are missing for most households. Walk-ins are recorded as headcounts, not people.
- Confirm who will enter paper Study Hall attendance and how meetings will be logged going forward. The old Google Form is being replaced, but the SOW provides no Salesforce meeting-entry path.
- The Developer Edition org lacks Nonprofit Cloud / Program Management. The case sign-up link was dead, two trial orgs were generic, and the available permission-set licenses were checked.

## Data model and rationale

Accounts represent households and Contacts represent youth, guardians, and mentors (Person Accounts are assumed off). Custom Program, Program Enrollment, Mentor Match, Mentoring Meeting, and Study Hall Attendance objects mirror the required Program Management shape because the native product is unavailable in this org. The youth summary is read-only and uses these relationships to show enrollment, waiting, match, meeting, and attendance context.

## What I cut

No mentor suggestions or auto-matching, background-check provider integration, data cleansing/deduplication, pickup-restriction display, meeting logging from the summary, or mentor mobile/portal access. The matching trigger enforces the provisional rules only for newly saved Active matches; it does not repair or block untouched historical records.

## One thing to add next

Harden Contact row- and field-level access for front-desk volunteers with a lean page layout and profile that hide birthdate and referral source. The component alone does not prevent opening the standard Contact page.
