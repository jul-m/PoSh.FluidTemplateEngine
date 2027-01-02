# Contributing to PoSh.FluidTemplateEngine

Thank you for your interest in contributing! This document provides guidelines and instructions for contributing to this project.

## How to Contribute

### Reporting Bugs

Before submitting a bug report:

1. Check the [existing issues](https://github.com/jul-m/PoSh.FluidTemplateEngine/issues) to see if the problem has already been reported.
2. If not, [open a new issue](https://github.com/jul-m/PoSh.FluidTemplateEngine/issues/new?template=bug_report.md) using the bug report template.

Include as much detail as possible:
- PowerShell version (`$PSVersionTable`)
- .NET version (`dotnet --version`)
- Operating system
- Minimal reproduction steps
- Expected vs. actual behavior

### Suggesting Features

[Open a feature request](https://github.com/jul-m/PoSh.FluidTemplateEngine/issues/new?template=feature_request.md) using the feature request template. Describe the use case and expected behavior.

### Submitting Pull Requests

1. **Fork** the repository and create a branch from `main`, named as described in [Branch Names](#branch-names).
2. **Build** and **test** your changes locally (see below).
3. **Follow** the coding conventions described in this document.
4. **Write or update tests** for any changed functionality.
5. **Submit** a pull request with a clear description of the changes.

### Branch Names

The name of the source branch decides whether merging the pull request delivers a new build of the module:

| Branch | Use for | New build on merge |
|--------|---------|--------------------|
| `fix/*` | Bug fixes and any other change to the shipped module that adds no feature | Yes |
| `feat/*` | New features | Yes |
| `dependabot/nuget/*` | .NET dependency updates (created by Dependabot) | Yes |
| `docs/*` | Documentation that is not part of the module | No |
| Any other name (`ci/*`, `test/*`, `chore/*`...) | Workflows, tests, repository maintenance | No |

Cmdlet help (`Get-Help`) is generated from the XML comments in `src/` and ships with the module: use
`fix/*` or `feat/*` to change it.

## Versioning

The PowerShell module uses a **three‑digit version scheme** (`major.minor.patch`).

- The **major** and **minor** digits are derived from the version of `Fluid.Core` that
  the module is built against. For example, if the project references `Fluid.Core
  2.31.x`, the module version will start with `2.31`.
- The **patch** digit is incremented for each new build of *this* repository. It
  resets to `0` whenever the major or minor version of `Fluid.Core` changes,
  reflecting that a new upstream API surface may require a new baseline.

Not every build is published to the PowerShell Gallery, so published versions can skip
patch numbers.

This scheme keeps module versions aligned with the underlying engine while
allowing independent hot‑fixes and improvements.

Do not edit the version in the project file or the manifest: the CI workflow sets it in the pull request.

## Build and Release Process

### CI (`ci.yml`)

The workflow never writes to `main`: every change, including the version, goes through a pull request.

On each pull request:

1. **Version**: on branches that deliver a new build (see [Branch Names](#branch-names)), commits the next
   version to the pull request branch. Pull the branch before adding commits. Merges `main` at the same
   time if the branch is behind.
2. **Build**: packages the module on Ubuntu and uploads it as an artifact.
3. **Test**: runs the Pester tests against that artifact on Ubuntu, Windows and macOS. Each job
   tests the first release (`7.x.0`) of every PowerShell version, from the minimum declared in the module
   manifest to the newest stable one. The list is computed on each run by
   `.github/scripts/Test-PowerShellVersions.ps1`, which also works locally.
4. **CI result**: succeeds only if all previous jobs did. This is the only check to require before merging.

After each merge, the workflow builds and tests the merge commit, then:

1. **Create pre-release**, only if the branch delivers a new build: creates a GitHub pre-release and its tag on
   the merge commit, with the module ZIP and notes covering everything since the latest full release. Then
   starts the Release workflow for that tag.
2. **Update open pull requests**: merges `main` into every other open pull request, sets the next version of
   those that deliver a new build, and runs their CI again. A branch that conflicts with `main`, or that
   GitHub refuses to update because it changes workflow files, is skipped with a warning: merge `main` into it
   manually.

Pull requests from forks cannot be updated by the workflow: merge `main` into them manually. Their version is
set in the build only, and the next pull request updates it in the repository.

#### Repository settings

The default message of squash merges must be **Pull request title** (**Settings > General > Pull Requests > Allow
squash merging**). Version commits contain `[skip ci]`, and so may the changelogs quoted by Dependabot: once
copied to `main`, it would prevent the workflow from running after the merge.

The ruleset of `main` must use these settings:

- **Require a pull request before merging**, without any bypass for GitHub Actions.
- **Require status checks to pass**, with `CI result` as the only required check. Jobs can then be added,
  renamed or removed without changing the ruleset.
- **Require branches to be up to date before merging**, so that two pull requests cannot be merged with the
  same version.

### Release (`release.yml`)

Publishes a pre-release to the PowerShell Gallery. It starts automatically for each new pre-release and
waits for a maintainer to approve the deployment to the `release` environment:

- **Approve** to publish it as a full release.
- **Reject** to keep it as a GitHub pre-release only. It can still be published later.

To publish with a suffix such as `beta`, or to publish a tag later, start it manually from
**Actions > Release > Run workflow**:

1. Select the **tag** to publish under *Use workflow from*. Branches are rejected.
2. Leave `prerelease-name` empty for a full release, or set the suffix.
3. Approve the deployment.

The workflow publishes the ZIP attached to the GitHub release, without rebuilding it:

| `prerelease-name` | PowerShell Gallery version | GitHub release |
|-------------------|----------------------------|----------------|
| Empty | `3.0.2` | Becomes the latest release |
| `beta` | `3.0.2-beta` | Stays a pre-release |

The same tag can be published as `beta` first, then as a full release. A failed run can be started
again: a version already on the Gallery is not uploaded twice.

## Development Setup

### Prerequisites

- [PowerShell 7.4+](https://github.com/PowerShell/PowerShell)
- [.NET 10 SDK](https://dotnet.microsoft.com/download/dotnet/10.0) or later (see `global.json`); the module itself targets .NET 8
- [Pester 5](https://pester.dev/) (for running tests)

### Building

All workflows go through `run.ps1`:

```powershell
# Build and package the module
pwsh -NonInteractive ./run.ps1 -Mode Package

# The packaged module is output to: out/publish/PoSh.FluidTemplateEngine/
```

### Running Tests

```powershell
# Build first, then run tests
pwsh -NonInteractive ./run.ps1 -Mode Package
pwsh -NonInteractive ./run.ps1 -Mode Tests
```

Requires Pester 5 to be installed. Test helpers are included in `tests/_pwsh.tests.tools.ps1`.

### Generating Documentation

```powershell
pwsh -NonInteractive ./run.ps1 -Mode Documentation
```

Requires the [PoSh.CmdletDoc](https://github.com/jul-m/PoSh.CmdletDoc) module to be installed or available in your `$env:PSModulePath`.

## Coding Conventions

### C# (src/)

- **Namespace**: `PoSh.FluidTemplateEngine.Cmdlets` for cmdlets, `PoSh.FluidTemplateEngine.Core` for internal logic.
- **Cmdlet naming**: `[Verb][Noun]Cmdlet.cs` → PowerShell `Verb-Noun` (e.g., `FormatLiquidStringCmdlet.cs` → `Format-LiquidString`).
- **XML doc comments**: Written in **French** (they generate the PowerShell help content via `XmlDoc2CmdletDoc`).
- **Async bridging**: Fluid async calls are bridged synchronously with `.GetAwaiter().GetResult()`.
- **Error handling**: Use `ThrowTerminatingError` for parse failures, `WriteError` for runtime issues.
- **Nullable**: Enabled project-wide. Handle nullability properly.

### PowerShell (tests/, examples/)

- Use `Should -BeExactly` for string comparisons in Pester tests.
- Test files follow `Verb-Noun.Tests.ps1` naming (e.g., `Format-LiquidString.Tests.ps1`).
- Each test file starts with `BeforeAll { Initialize-TestEnvironment }`.
- Reset config with `Set-FluidModuleConfig -Reset` per `Describe` block.

### Commit Messages

Follow [Conventional Commits](https://www.conventionalcommits.org/):

```
feat: add new parameter to Format-LiquidString
fix: handle null model in PsModelConverter
docs: update installation instructions
test: add tests for strict filter validation
chore: update Fluid.Core to 2.32.0
```

## Project Structure

```
├── src/                           # C# source code
│   ├── Cmdlets/                   # One PSCmdlet class per cmdlet
│   └── Core/                      # Internal engine & utilities
├── tests/                         # Pester 5 tests
├── examples/                      # Usage examples
├── docs/                          # Documentation (English)
│   └── Cmdlets/                   # Auto-generated cmdlet reference
├── .github/                       # GitHub templates and workflows
└── run.ps1                        # Build/test/docs orchestrator
```

## Adding a New Cmdlet

1. Create `src/Cmdlets/{Verb}{Noun}Cmdlet.cs` inheriting `PSCmdlet`.
2. Add `[Cmdlet(Verbs*.Verb, "Noun")]` and `[OutputType]` attributes.
3. Write XML doc comments in French with `<example>` blocks.
4. Delegate core logic to `FluidManager` or a new `Core/` class.
5. Add corresponding `tests/{Verb}-{Noun}.Tests.ps1`.
6. Rebuild (`-Mode Package`) and regenerate docs (`-Mode Documentation`).

## Adding a Custom Extension (Filter / Tag / Block / Operator)

Custom extensions are registered via `Register-Liquid{Filter|Tag|Block|Operator}` cmdlets, which store `ScriptBlock` delegates in `FluidManager`'s static dictionaries. Registering invalidates the engine cache. Three tag/block variants exist: `Empty`, `Identifier`, `Expression` (see `LiquidTagType` enum).

## License

By contributing, you agree that your contributions will be licensed under the [Apache License 2.0](LICENSE).
