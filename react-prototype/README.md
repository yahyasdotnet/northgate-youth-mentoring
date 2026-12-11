# React prototype

Prototype only. The real component is the LWC in force-app/main/default/lwc. This shows the same summary in React, as a starting point for Salesforce Multi-Framework.

```sh
npm install && npm run dev   # http://localhost:5173/
npm test                     # vitest
```

All names and numbers in `src/mockData.json` are fictional. Dates are stored as "days ago" so the 21-day warning always demos the same way. Nothing here touches Salesforce.

## Tab 1: Youth summary

Pick a sample record from the dropdown. It covers every state of the LWC:

- active match with a recent meeting (Ava Larkin), stale match with the "No meeting in N days" warning after 21 days (Theo Brandt), waiting for a mentor (Noor Castellan)
- drop-in kid with no enrollments but Study Hall attendance: "Drop-in, not registered", Saturdays still counted (Dev Marlow)
- two kids with the same name told apart by household street (Sam Ortiz, Elm Rd / Birch St)
- a Closed One-to-One enrollment (Jo Pell)
- a mentor record, which shows "This summary is for youth records." (Marcus Veldt)

Guardians show their role. The Mentoring section is hidden unless the youth has an Active or Waiting One-to-One Mentoring enrollment or a live match. The summary is read-only and shows no birthdate, referral source or court order.

## Tab 2: Match rule demo

Checks a mentor and youth against the same rules as `MentorMatchTriggerHandler`. The logic is one pure function, `validateMatch` in `src/matchRules.js`:

1. Mentor background check must be Cleared.
2. At most 2 active matches per mentor.
3. No duplicate active mentor and youth pair. This is checked first and is the only message shown.
4. Youth needs an Active or Waiting One-to-One Mentoring enrollment.
5. Editing an existing match is not re-checked unless it becomes Active or its mentor or youth changes, so a mentor already over the limit (Victor Raines has 3) can still have a match edited.

Every other failing rule is shown as its own message. Tests are in `src/matchRules.test.js` and `src/summary.test.js`.
