# CI/CD Status and Activation Plan

Two independent workflow templates exist:

- `.github/workflows/android.yml`
- `.github/workflows/ios.yml`

They are intentionally limited to manual `workflow_dispatch` triggers while native projects do not exist. Each performs an honest preflight and fails with an explanation; neither claims to build or test absent code. No secrets or signing credentials are required.

## Activation checklist

When a native project is initialized:

1. Pin runner and toolchain versions intentionally.
2. Replace preflight-only steps with verified local build, test, lint, and formatting commands.
3. Add least-privilege `contents: read` permissions and dependency caching with lockfile/wrapper-based keys.
4. Upload useful build/test artifacts with bounded retention where practical.
5. Add `push` and `pull_request` path filters.

Android filters should include `android/**`, its workflow, and relevant shared paths such as `specs/**`. iOS should mirror that for `ios/**`. Changes to shared specifications may trigger both. Documentation-only changes should trigger a platform only when they can affect its validation.

Path-filtered required checks can remain pending when a workflow is skipped. Before making checks required, choose either always-triggered workflows with conditional jobs, GitHub rulesets that tolerate skipped workflows, or small required gate workflows. Document the chosen repository policy.

Suggested eventual validation order is compile/build, unit tests, static analysis, formatting, then artifact upload. Never add placeholder commands that always succeed.
