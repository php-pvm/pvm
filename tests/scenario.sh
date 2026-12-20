#!/usr/bin/env bash
# pvm's end-to-end test. tests/run.sh runs it inside a throwaway container, as
# a user with passwordless sudo, with the repository mounted at /opt/pvm.
#
# MODE=full     add the repository, then install, switch and remove versions
# MODE=refused  the release isn't published, so `pvm repo` must refuse it
set -uo pipefail

mkdir -p ~/.local/bin
ln -sfn /opt/pvm/pvm ~/.local/bin/pvm
export PATH=$HOME/.local/bin:$PATH

passed=0
failed=0
out=''
rc=0

# run CMD...: runs a command with no input, keeping its output and exit status.
run() {
  out=$("$@" 2>&1 </dev/null)
  rc=$?
}

# answer TEXT CMD...: like run, with TEXT as the command's input.
answer() {
  local text=$1
  shift
  out=$(printf '%s\n' "$text" | "$@" 2>&1)
  rc=$?
}

# check DESCRIPTION TEST...: records whether TEST succeeds, and shows the last
# command's output when it doesn't.
check() {
  local description=$1
  shift
  if "$@"; then
    passed=$((passed + 1))
    printf 'ok    %s\n' "$description"
  else
    failed=$((failed + 1))
    printf 'FAIL  %s\n' "$description"
    printf '%s\n' "$out" | sed 's/^/      | /'
  fi
}

# Tests on the last command's exit status and output
exited() { ((rc == $1)); }
says() { [[ $out == *"$1"* ]]; }
says_all() {
  local text
  for text; do says "$text" || return 1; done
}
refused_with() { exited 1 && says "$1"; }
no_control_characters() { [[ ! ${out//$'\n'/} =~ [[:cntrl:]] ]]; }
names_a_version() { [[ $out =~ ^pvm\ [^[:space:]]+$ ]]; }
printed_php() { [[ $out == "$1".* ]]; }

# Tests on the system
php_is() { [[ $(php -r 'echo PHP_MAJOR_VERSION, ".", PHP_MINOR_VERSION;') == "$1" ]]; }
# tool_is NAME VERSION: the NAME alternative points at VERSION's command. (Not
# the end of the link chain: /usr/bin/phar8.5 is itself a link to phar.phar8.5.)
tool_is() { [[ $(readlink "/etc/alternatives/$1") == "/usr/bin/$1$2" ]]; }
gone() { [[ ! -e $1 ]]; }
installed() { [[ $(dpkg-query -W -f '${Status}' "$1" 2>/dev/null) == 'install ok installed' ]]; }
xdebug_on() { grep -qix xdebug <<<"$("php$1" -m)"; }
# xdebug_is on|off VERSION...: xdebug is in that state in every VERSION
xdebug_is() {
  local state=$1 version now
  shift
  for version; do
    if xdebug_on "$version"; then now=on; else now=off; fi
    [[ $now == "$state" ]] || return 1
  done
}

full() {
  run pvm --version
  check '--version names the version' names_a_version
  run pvm help
  check 'help works' exited 0
  run pvm no-such-command
  check 'an unknown command is a usage error' exited 2

  run pvm repo --yes
  check 'repo adds packages.sury.org/php' exited 0
  check 'repo says the repository is there' says 'apt now has the PHP repository'
  run pvm repo
  check 'repo run again finds it' says 'apt has the PHP repository'
  run pvm show
  check 'show lists 8.4 and 8.5' says_all 8.4 8.5

  run pvm install 8.4
  check 'install 8.4' exited 0
  check 'php is 8.4' php_is 8.4
  run pvm ext-install xdebug
  check 'ext-install xdebug' exited 0
  check 'xdebug loads in 8.4' xdebug_on 8.4
  run pvm ext-install dev
  check 'ext-install refuses dev, which is part of PHP' refused_with 'part of PHP'

  run pvm install 8.5
  check 'install 8.5' exited 0
  check 'installing 8.5 keeps 8.4 as the default' php_is 8.4
  check '8.5 gets the extensions 8.4 has' installed php8.5-xdebug
  check '8.5 gets the xdebug state 8.4 has' xdebug_is on 8.5

  run pvm 8.5
  check 'switch to 8.5' exited 0
  check 'php is 8.5' php_is 8.5
  check 'phar follows the default' tool_is phar 8.5

  run pvm xdebug off
  check 'xdebug off' exited 0
  check 'xdebug is off in 8.4 and 8.5' xdebug_is off 8.4 8.5
  run pvm xdebug on
  check 'xdebug is on in 8.4 and 8.5' xdebug_is on 8.4 8.5

  # shellcheck disable=SC2016 # expanded by the inner shell
  run bash -c 'eval "$(pvm init bash)" && pvm use 8.4 >/dev/null && php -r "echo PHP_VERSION;"'
  check 'pvm use 8.4 changes the shell' printed_php 8.4
  check 'pvm use leaves the system default' php_is 8.5
  mkdir -p ~/project/src
  echo 8.4 >~/project/.php-version
  # shellcheck disable=SC2016 # expanded by the inner shell
  run bash -c 'cd ~/project/src && eval "$(pvm init bash)" && pvm use >/dev/null && php -r "echo PHP_VERSION;"'
  check 'pvm use reads .php-version from a parent folder' printed_php 8.4
  printf '\033[2Jnonsense\n' >~/project/.php-version # an escape code that clears the screen
  # shellcheck disable=SC2016 # expanded by the inner shell
  run bash -c 'cd ~/project && eval "$(pvm init bash)" && pvm use'
  check 'pvm use refuses a .php-version that names no version' refused_with "doesn't name a PHP version"
  check "the file's control characters aren't printed as they are" no_control_characters

  run pvm remove 8.5
  check 'remove refuses the system default' refused_with 'system default'
  run pvm 8.4
  answer y pvm remove 8.5
  check 'remove 8.5' exited 0
  check 'php8.5 is gone' gone /usr/bin/php8.5
  check '/etc/php/8.5 is gone' gone /etc/php/8.5
  check 'php is still 8.4' php_is 8.4
}

refused() {
  run pvm repo --yes
  check 'repo refuses the release' exited 1
  check 'repo says why' says 'has no packages for'
  check 'repo says which releases are covered' says 'deb.sury.org/#supported-releases'
  check 'repo changes nothing' gone /etc/apt/sources.list.d/php.sources
}

printf '%s\n' "$(grep -m 1 '^PRETTY_NAME=' /etc/os-release)"
case ${MODE:-full} in
  full) full ;;
  refused) refused ;;
  *)
    echo "unknown MODE: $MODE" >&2
    exit 2
    ;;
esac
printf '%d passed, %d failed\n' "$passed" "$failed"
((failed == 0))
