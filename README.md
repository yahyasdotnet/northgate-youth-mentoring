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
