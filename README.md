# pvm

Switch between PHP versions installed side by side on Debian and Ubuntu.

pvm manages the `phpX.Y` packages from
[packages.sury.org/php](https://deb.sury.org/), the repository that replaced
`ppa:ondrej/php`. It sets the system default, picks a version for one shell or
one project, installs and removes versions along with the extensions your other
versions have, and turns xdebug on and off for all of them. It is a single bash
script that works through apt and Debian's alternatives system.

## Supported systems

pvm needs a release that packages.sury.org publishes for. The repository
follows the distributions' own support: Debian stable and oldstable, and Ubuntu
LTS releases during their standard support. Currently that is:

- Debian 12 (bookworm) and 13 (trixie)
- Ubuntu 22.04 (jammy, until June 2027), 24.04 (noble) and 26.04 (resolute)

pvm is tested on all five, on amd64. The repository also builds arm64 and armhf
packages. The maintainer's
[table of supported releases](https://deb.sury.org/#supported-releases) has the
end dates.

Derivatives work through the release they are built on when their
`/etc/os-release` names it in `UBUNTU_CODENAME` or `DEBIAN_CODENAME`, as Linux
Mint, Pop!_OS, elementary OS and Zorin OS do.

`pvm repo` refuses releases the repository doesn't cover: Ubuntu interim
releases such as 25.10, Debian testing and unstable, rolling distributions such
as Kali, and derivatives with their own release names such as Devuan. The rest
of pvm still works on those, with the PHP versions the distribution ships.

Fedora, RHEL, Arch, openSUSE, Alpine and macOS are not supported.

## Requirements

- bash 4.4 or later, apt and sudo, which every supported release has
- curl, for `pvm repo` and for the support dates in `pvm show`
- jq (optional), for the support dates in `pvm show`

## Install

Download the script from the latest release and load its shell integration
from `~/.bashrc`:

```bash
mkdir -p ~/.local/bin
curl -fsSL -o ~/.local/bin/pvm \
  https://github.com/php-pvm/pvm/releases/latest/download/pvm
chmod +x ~/.local/bin/pvm
cat >> ~/.bashrc <<'EOF'
# pvm: per-shell PHP versions (pvm use) and tab completion
if [ -x ~/.local/bin/pvm ]; then eval "$(~/.local/bin/pvm init bash)"; fi
EOF
```

Then open a new terminal. The integration adds `pvm use` and tab completion;
the other commands work without it. To install a particular release, replace
`latest/download` with `download/` and the release's tag, such as
`download/v0.1.0`. Each release also has a `pvm.sha256` file for checking the
download with `sha256sum -c`.

## Getting started

```bash
pvm repo          # add packages.sury.org/php to apt (says what it will do)
pvm show          # the versions apt can install, with upstream support
pvm install 8.4   # PHP 8.4, with the extensions your other versions have
pvm 8.4           # make 8.4 the system default
pvm use 8.3       # use 8.3 in this shell only
```

If apt still uses `ppa:ondrej/php`, which no longer gets updates, `pvm repo`
moves it to packages.sury.org with the maintainer's migration package.

## Commands

### Versions

- `pvm` lists the installed versions. `*` marks the system default and `>` the
  version this shell uses.
- `pvm X.Y` makes PHP X.Y the system default for `php`, `phar`, `phpize`,
  `php-config`, `php-cgi` and `phpdbg`.
- `pvm use X.Y` uses PHP X.Y in this shell only. `pvm use system` goes back to
  the system default.
- `pvm use` with no version reads the nearest `.php-version` file in the
  current folder or above it. The file names a version such as `8.3`; `8.3.12`
  and `php8.3` work too. pvm doesn't switch by itself when you change folders.
- `pvm show` lists the ten newest versions apt can install, with their support
  status from [endoflife.date](https://endoflife.date/php).
- `pvm install X.Y` installs PHP X.Y with the extensions the other versions
  have, and names any that have no package for X.Y yet.
- `pvm remove X.Y` uninstalls PHP X.Y. apt lists what goes and asks first.

### Extensions

- `pvm ext-show [TEXT]` lists the extensions apt offers and the installed
  versions that have each. TEXT filters by name or description.
- `pvm ext-install EXT [EXT ...]` installs extensions for every installed
  version.
- `pvm ext-remove EXT [EXT ...]` removes extensions from every installed
  version.
- `pvm xdebug [on|off]` shows xdebug's state, or turns it on or off for every
  version.

EXT is the package suffix: `pvm ext-install gmp` installs `php8.4-gmp`,
`php8.5-gmp` and so on. `ext-gmp` and `php-gmp` work too.

### Setup and shell

- `pvm repo [--yes]` adds packages.sury.org/php to apt, or moves to it from
  `ppa:ondrej/php`. It prints what it will change and asks first; `--yes` skips
  the question.
- `pvm init bash` prints the shell integration that `~/.bashrc` loads.
- `pvm help` shows the commands.

## What pvm changes

- **The system default.** `pvm X.Y` sets the alternatives for the command-line
  tools to X.Y in manual mode, so a newer version installed later doesn't take
  over `php`. `pvm install` and `pvm remove` leave the default where it was.
- **One shell.** `pvm use` puts a folder of links to X.Y's tools, under
  `~/.local/share/pvm/shims`, at the front of `PATH`.
- **Web servers.** Apache's mod_php and php-fpm keep serving the version they
  are set up with. pvm switches the command line only.
- **xdebug.** `pvm xdebug on` and `off` enable or disable the module for every
  version, for the command line and web servers alike. They then print the
  reload command for any web server that is running. Settings for every
  version's command line go in `/etc/php/xdebug-overrides.ini`, a file you
  create; pvm links it into each version.
- **sudo.** Commands that change the system run sudo themselves, so they ask
  for your password. Listing commands and `pvm use` don't need root.

## Uninstall

```bash
rm ~/.local/bin/pvm
rm -rf ~/.local/share/pvm ~/.cache/pvm
```

Then delete the two pvm lines from `~/.bashrc`. The PHP versions and the apt
repository stay installed; remove them with apt if you no longer want them.

## About the packages

The PHP packages come from [deb.sury.org](https://deb.sury.org/), run by Ondřej
Surý, who also maintains PHP in Debian. He provides it largely in his own time;
buying commercial support through
[PHP LTS by Freexian](https://www.freexian.com/lts/php/) helps support the
project. pvm is an independent tool and not affiliated with either.

## Security

To report a vulnerability, follow the [security policy](SECURITY.md) instead of
opening a public issue.

## License

pvm is released under the [MIT License](LICENSE).
