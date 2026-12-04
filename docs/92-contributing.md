# Contributing guidelines

When seeking to [contribute](https://github.com/ClarifiedSecurity/catapult/blob/main/.github/CONTRIBUTING.md) to this project, please follow these steps:

1. **Open an issue first.** Whether you found a bug or have an improvement in mind, [open an issue](https://github.com/ClarifiedSecurity/catapult/issues) and wait for a maintainer to review it. If you already have a fix and are willing to submit a pull request, mention that in the issue.

2. **Create a pull request only after a maintainer confirms it.** The fix or feature might already be in the works without you knowing about it, so waiting for confirmation avoids duplicate effort. Fork the project, make your changes and open a pull request that references the issue. We might ask you to make some changes before accepting it. This is not a reflection on you as a developer, but rather on the direction of the project.

3. **Lint your code.** Before committing, make sure your code is linted with the recommended tools:
   - [ansible-lint](https://ansible.readthedocs.io/projects/lint/) for Ansible code, using the [ansible-lint.yml](https://github.com/ClarifiedSecurity/catapult/blob/main/ansible-lint.yml) configuration file.
   - [Prettier](https://prettier.io/) for formatting YAML, JSON, Markdown and other supported files.

4. **Write good commit messages.** Commit in small, logical chunks and keep the commit messages (titles) clear and concise, since they are used to automatically generate the changelog when releasing new versions of the project.

   Commit messages (titles) must contain the following components:
   - What was changed
   - Where it was changed
   - Why it was changed (when applicable)

   Examples:
   - Updated the default Ansible version in requirements file.
   - Updated the docker-entrypoint.sh script to avoid race condition for certificate updates.
