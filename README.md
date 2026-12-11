# Northgate Youth Mentoring Salesforce Package

Salesforce DX source for a read-only youth summary and mentor-match validation.
It targets API 68.0 and uses custom objects to mirror the Program Management
shape because the plain Developer Edition org does not provide Nonprofit Cloud
/ Program Management.

## Prerequisites

- Salesforce CLI (`sf`)
- A Salesforce org that supports the metadata in this project
- Node.js and npm only if running Lightning Web Component Jest tests

## Deploy and test

Authenticate to the target org if needed, then deploy:

```sh
sf org login web --alias northgate-de --instance-url https://login.salesforce.com
sf project deploy start --target-org northgate-de
sf apex run test --target-org northgate-de --test-level RunLocalTests --wait 10
```

Validate without applying the deployment:

```sh
sf project deploy validate --target-org northgate-de --test-level RunLocalTests --wait 10
```

Use the target org's alias in place of `northgate-de` as needed. Do not run
`scripts/load.apex` as part of deployment; it is a one-time sample-data loader
and is intentionally excluded from version control.

## Mentor match rules

`MentorMatchTrigger` (before insert/update) calls
`MentorMatchTriggerHandler.validateActiveMatches`. A match is validated only when
it is inserted as Active, becomes Active, or its mentor or youth changes, so
editing existing records (for example a start date) is never blocked. Rules, in
order, each reporting its own error:

1. An active match needs both a mentor and a youth.
2. No duplicate Active match for the same mentor and youth. If this fails, the
   remaining rules are skipped for that record.
3. The mentor's background check must be Cleared.
4. A mentor may have at most 2 Active matches.
5. The youth needs an Active or Waiting One-to-One Mentoring enrollment.

`MentorMatchTriggerHandler.skipValidation` is `@TestVisible` and exists only so
tests can create data that the rules would now refuse. Never set it in
production code.

## List views

Program, Program Enrollment and Study Hall Attendance each have an `All` list
view, visible to all users.
