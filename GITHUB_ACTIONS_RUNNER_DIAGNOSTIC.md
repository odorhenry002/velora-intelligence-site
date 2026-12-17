# GitHub Actions runner allocation diagnostic

## Summary

The Velora website health-check jobs are failing before GitHub assigns a hosted runner. This is not currently evidenced as an HTML, JavaScript, link, or test-step failure: the affected jobs have no runner and no executed steps.

## Failed verification jobs

| Workflow run | Job | Result | Runner ID | Steps |
|---|---:|---|---:|---:|
| https://github.com/odorhenry002/velora-intelligence-site/actions/runs/49917838242 | 153848213975 | failure | 0 | 0 |
| https://github.com/odorhenry002/velora-intelligence-site/actions/runs/49917838139 | 153848211547 | failure | 0 | 0 |
| https://github.com/odorhenry002/velora-intelligence-site/actions/runs/49916618355 | 153843917584 | failure | 0 | 0 |

The failed jobs completed in roughly 2–3 seconds. GitHub's job-log endpoint returned 404 because no runner log was produced.

## Control: GitHub Pages deployment

On the same commit (701032bcd50a1e628043d017d4c0dfb2b269b639), GitHub Pages deployment succeeded:

- Run: https://github.com/odorhenry002/velora-intelligence-site/actions/runs/49917836256
- Build job runner: 1000001256
- Build, artifact upload and deploy steps executed successfully.

This shows that at least the Pages deployment workflow could obtain GitHub-hosted runners on that commit. It does not explain why the two verification jobs were rejected before runner assignment.

## Checks for the repository owner

1. Open a failed run and inspect its Annotations / job summary for a runner-provisioning, policy, or billing message.
2. Open repository Settings → Actions → General and confirm GitHub-hosted runners and the required actions are permitted.
3. Check the owner account's Settings → Billing and licensing → Usage for Actions restrictions, spending limits, or failed payments. Do not purchase an upgrade unless GitHub identifies a billing restriction.
4. If there is no actionable annotation, contact GitHub Support and include the failed run/job IDs above, the successful Pages control run, and the observation that failed jobs have runner_id=0, an empty runner name, zero steps, and no logs.

## Important

Do not weaken or mark the verification workflow successful with continue-on-error merely to hide the failure. Keep the release check visible until it runs and its actual tests pass.


## Latest verification (16 December 2026)

- Health-check run https://github.com/odorhenry002/velora-intelligence-site/actions/runs/49927630876 failed before runner allocation: runner_id=0, no runner name, zero steps. The validator and HTTP checks did not execute.
- Pages deployment run https://github.com/odorhenry002/velora-intelligence-site/actions/runs/49927628803 succeeded for commit 65c416a0f805d9dc4c453da67f05bddd444ae41a, including build, artifact upload and deploy.
- Do not interpret the Pages deployment success as a passing health-check suite.

- Latest health-check run https://github.com/odorhenry002/velora-intelligence-site/actions/runs/49928039214 again failed before runner allocation (runner_id=0; zero steps).
- Latest Pages deployment run https://github.com/odorhenry002/velora-intelligence-site/actions/runs/49928037923 was still in progress at the last check for commit 90f208a11219ea5699e1b6fe4b0973bc40e341b1.


## Latest verification (17 December 2026)

- Health-check run https://github.com/odorhenry002/velora-intelligence-site/actions/runs/49945988157 failed before runner allocation: its only job (153945707938) completed with failure, runner_id=0, no runner name, and steps=null. The job-log endpoint returned 404, so no validator or HTTP-check output was produced.
- Pages deployment run https://github.com/odorhenry002/velora-intelligence-site/actions/runs/49945985664 succeeded for commit b792f506e0354a4f5549ae8db4f3ec67fba41eaa. The build job completed checkout and artifact upload; the deploy job completed "Deploy to GitHub Pages" successfully; the report-build-status job also succeeded.
- The same Pages deployment success / health-check runner-allocation failure pattern also occurred for commit 73dba896c4c3b8f0e997fc33ba9c43ed47b2e77d.
- Conclusion: the latest site source was successfully built and deployed by GitHub Pages, while the separate health-check workflow remains blocked before execution. Do not label the health-check tests as passed. Continue investigating the repository/account hosted-runner policy or GitHub-side runner allocation, and do not suppress the failed check.


## Latest verification — 17 December 2026, 19:05 WAT

- Source validation run [50121927728](https://github.com/odorhenry002/velora-intelligence-site/actions/runs/50121927728) failed before runner assignment. Its only job (154546068542) has runner_id=0, empty runner name and no steps.
- Website health run [50121927706](https://github.com/odorhenry002/velora-intelligence-site/actions/runs/50121927706) failed before runner assignment. Its only job (154546067082) has runner_id=0, empty runner name and no steps.
- GitHub Pages deployment [50121924506](https://github.com/odorhenry002/velora-intelligence-site/actions/runs/50121924506) succeeded for commit `5fb173e6975dcf11d765c67314a2a555969c4142`, including the public Platform Execution Log page and homepage/command-dashboard links.
- The failed workflows still have not run the source validator or HTTP checks. The repository owner must inspect GitHub-hosted runner permissions/account restrictions or raise the runner_id=0 evidence with GitHub Support. Do not suppress these checks or claim they passed.
