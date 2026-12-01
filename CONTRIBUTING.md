# Contributing to Flipbook

Thanks for helping improve Flipbook. You can prepare a pull request without access to any Flipbook Labs secrets.

## Quick start

Install [Rokit](https://github.com/rojo-rbx/rokit/) before running the setup commands below. Roblox Studio is required only for manual plugin testing.

1. [Fork Flipbook](https://github.com/flipbook-labs/flipbook/fork), then clone your fork and add the main repository as `upstream`:

   ```sh
   git clone https://github.com/<your-account>/flipbook.git
   cd flipbook
   git remote add upstream https://github.com/flipbook-labs/flipbook.git
   ```

2. Create a branch from the latest `main`:

   ```sh
   git fetch upstream
   git switch -c my-change upstream/main
   ```

3. Install the pinned tools and packages. The install also creates your local `.env` from `.env.template`:

   ```sh
   rokit install
   lute run install
   ```

4. Make your change and add one file under [`.changes/`](.changes/README.md) describing its user-visible effect. Internal-only changes still use a patch entry.

5. Run the repository checks:

   ```sh
   lute run check
   ```

6. Push your branch to your fork and open a pull request against `flipbook-labs/flipbook:main`.

Fork pull requests run builds without secrets. Cloud tests and storybook preview publishing consume those build artifacts on separate protected runners and may wait for a maintainer to approve them. You do not need a Flipbook Labs Open Cloud key for this process.

Screenshots of visible changes help reviewers, but a maintainer can capture them if you can't. An automated reviewer, Greptile, also comments on each pull request. Address the comments that make sense and reply to the ones that don't. Maintainers handle approvals and merging.

See the [full onboarding guide](docs/obsidian-vault/contributing/onboarding.md) for build options, local cloud testing, and using Flipbook to develop Flipbook.
