# Security Policy

## Supported Versions

Only the [latest release](https://github.com/php-pvm/pvm/releases/latest) gets
security fixes. Each fix is a new release, so update before you report a
problem.

## Reporting a Vulnerability

Please **do not** open a public issue for a security vulnerability.

Report it privately through GitHub instead:
<https://github.com/php-pvm/pvm/security/advisories/new>

Include what an attacker can do, the steps to reproduce it, your distribution
and its release, and the output of `pvm --version`.

## What Counts

Commands that change the system run `sudo` themselves, with the rights you
already have. That alone is not a vulnerability. These are:

- A `.php-version` file, such as one in a project you cloned, that gets a
  command run, or makes `pvm use` pick anything but an installed PHP version.
- A version or extension name that gets another command run, or adds options to
  a command pvm runs with `sudo`.
- Data from endoflife.date, or pvm's copy of it in `~/.cache/pvm`, that gets a
  command run.
- Another user of the same computer changing what pvm runs or installs, through
  its files in `~/.cache/pvm` and `~/.local/share/pvm` or its temporary files.
- `pvm repo` making apt trust a signing key or packages that don't come from the
  PHP repository's maintainer.

Report problems in the PHP packages themselves to
[deb.sury.org](https://deb.sury.org/#bug-reporting), where they come from.
