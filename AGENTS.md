# Bootgly Kit — AI agent guide

Operating manual for AI coding agents working in a Bootgly Kit checkout.
Everything here works without a TTY. The human quick-start lives in
`README.md`; this file is the canonical reference for the non-interactive
flags, which are intentionally left out of the user-facing docs.

## What this kit is

- A starter checkout: your application lives in `projects/`; the framework is
  pinned as the `Bootgly/` git submodule.
- The kit is a delivery vehicle — **never commit to it**. Everything the
  tooling writes at its root is gitignored; update it with `php bootgly kit upgrade`
  (`php bootgly kit list` to see the releases, `php bootgly kit downgrade` to go
  back, `--json` and `--yes` for headless runs) — never `git pull`, which a kit
  generated from the template cannot do anyway. Your projects are the repositories: `create`
  boots each one (its own `.git`, scaffold as the initial commit; `--no-git`
  opts out), a URL import keeps its clone (history + `origin`), and Composer
  runs per project (`projects/<Name>/vendor/`).
- The shipped examples — the framework Demos plus every platform's projects —
  are imported automatically when the kit is prepared, as living guides for
  people and AI agents. They arrive UNBOOTED (no `.git`); adopt one with
  `php bootgly project <Name> boot`. A deleted example stays deleted.
- Platform submodules: `Console/` (opinionated CLI extras) and `Web/`
  (opinionated WPI extras). A fresh kit sets up BOTH — nobody is asked to
  choose — and `--platform=` is how a run asks for less.
- Initializing a platform lands it on a **release**: the newest tag reachable
  from the kit's pin (a stable one when it exists, otherwise the newest
  pre-release). It never moves forward past the pin. A submodule that shows as
  modified in `git status` right after a fresh install is that correction, not
  a change of yours — do not revert it, and do not use
  `git submodule update --remote`, which jumps to the branch tip and lands on
  unreleased development work.
- Run every command from the kit root as `php bootgly ...` (drop the `php `
  prefix if the CLI was installed globally with `php bootgly setup`; setup
  delegates only its fixed system operation through sudo when required).

## Building an application — the Bootgly rules

Before you write, review or answer questions about code under `projects/`, read
the Bootgly rules `kit boot` keeps in `projects/.agents/rules/` (linked at the
kit root as `.agents/rules/` and mirrored physically into every booted
`projects/<Name>/.agents/rules/`), one file per section:

- `.agents/rules/Architecture_principles.md`
- `.agents/rules/Coding_styles.md`
- `.agents/rules/Extensibility.md`
- `.agents/rules/Naming_conventions.md`
- `.agents/rules/Organizational_structures.md`
- `.agents/rules/Testing_guidelines.md`
- `.agents/rules/Workflow_pipelines.md`

Step-by-step recipes — the `bootgly-*` skills — live in `.agents/skills/` (and
in `projects/.agents/skills/` and every booted `projects/<Name>/.agents/skills/`).
Start your agent in the kit root, in `projects/`, or inside a booted
`projects/<Name>/` (`project <Name> boot` verifies `kit boot` is ready and equips
the project with `AGENTS.md` and `.agents/`). If you open a parent folder above
the kit, reference `<kit>/AGENTS.md` from that parent folder's own `AGENTS.md`.
If `.agents/` or `projects/AGENTS.md` is missing, run
`php bootgly kit boot --agents` (needed once after upgrading from an older
release).

@projects/AGENTS.md

## Non-interactive install

The canonical installer accepts arguments after `--`:

```sh
curl -fsSL https://bootgly.com/install | bash -s -- [DIR] [--yes] [--no-wizard]
```

| Argument | Effect |
| --- | --- |
| `DIR` | Target directory (default `bootgly.kit`) |
| `--yes` | Fully non-interactive: auto-approves dependency installs (git / PHP 8.5 / extensions via the system package manager), skips the wizard and the global-CLI offer |
| `--no-wizard` | Skips the project wizard (dependency prompts still ask on a TTY) |

With git/PHP/extensions already present, both flags touch nothing system-wide
— the installer only clones into the target directory. `--yes` drives the
system package manager (often via sudo) ONLY when a dependency is missing; on
a user's machine, confirm with them before letting it do that (prefer
`--no-wizard`, which fails fast naming what is missing).

When the default `php` is older than 8.5 but a versioned binary exists
(`php8.5` on Debian/sury, `php85` on RHEL/Remi and Alpine), the installer
detects and uses it, and prints the next steps with that prefix — substitute
it for `php` in every command in this guide.

Environment overrides:

- `BOOTGLY_KIT_REPO=<url|path>` — clone the kit from another remote.
- `BOOTGLY_TTY=0` — force Bootgly commands into non-interactive mode even on a
  PTY (rarely needed: `--yes` already bypasses every prompt).

## Create and import projects (headless)

```sh
php bootgly projects create <Name> [flags] --yes
```

`--yes` is what keeps `create` non-interactive on a TTY/PTY — without it the
wizard opens. Flags:

| Flag | Values | Notes |
| --- | --- | --- |
| `--from=` | `scratch` (default) \| `<source>` | `<source>` copies a shipped project, e.g. `Demo/HTTP_Server_CLI` (framework), `Demo/Snake` (Console), `Demo/Blog` (Web) |
| `--interfaces=` | `CLI` \| `WPI` | Scratch template: CLI console app or WPI web (HTTP) server. Default `CLI` |
| `--platform=` | `console` \| `web` \| `console,web` \| `none` | Platform submodules to initialize on first run. **A fresh kit without this flag initializes ALL platforms (network clones)** — pass `none` for a base-only setup |
| `--port=` | int | WPI only: HTTP port written into the project file (default `8080`; the `PORT` env overrides it at runtime) |
| `--description=`, `--version=`, `--author=` | string | Project metadata |
| `--no-git` | — | Skip the boot hook (the project's own git repository) on from-scratch creates |
| `--refresh` | — | With `--from=`, replace a target that is already a git repository (refused without it) |

Recipes:

```sh
# Console application (base platform only)
php bootgly projects create App --yes --platform=none

# Web (HTTP) server on port 8080
php bootgly projects create App --yes --platform=none --interfaces=WPI --port=8080

# Copy of a shipped example (framework sources work base-only)
php bootgly projects create MyServer --yes --platform=none --from=Demo/HTTP_Server_CLI

# Copy of a Web platform project (initializes Web/ when missing)
php bootgly projects create MyBlog --yes --platform=web --from=Demo/Blog

# Import from a git repository (the URL is required headless)
php bootgly projects import <url> [Name] --yes
```

Gotchas:

- `--from=<platform source>` requires that platform initialized — pass
  `--platform=console|web` in the same command, or the create fails with
  "not found in the platform folders".
- Project paths: the first segment starts uppercase and must not be a reserved
  name (`Bootgly`, `Console`, `Web`, `Data`, `Graphics`, `Embedded`,
  `Mobile`). Nested paths are fine: `App/API`.
- `projects import` without a URL is interactive-only; to copy a *named
  platform project* headless, use `create --from=<source>` instead.

## Operate

```sh
php bootgly projects list                        # registered projects (default marked)
php bootgly project <Name> start                # boot it — WPI servers daemonize (start
                                                # returns); console apps hold the terminal:
                                                # run those under a background task
php bootgly project <Name> stop                 # stop a running server project
php bootgly project <Name> migrate up           # when the project ships database/migrations
php bootgly project <Name> seed run             # when the project ships database/seeders
php bootgly project <Name> boot                 # initialize a project's own resources (AGENTS.md, .agents/ and git repo)
cd projects/<Name> && AI_AGENT=1 php ../../bootgly test   # that project's suites (agent output)
cd projects && AI_AGENT=1 php ../bootgly test             # every registered project, one merged run
php bootgly test --bootgly|--console|--web      # framework/platform suites (work from anywhere)
```

`bootgly test` resolves its scope from the working directory. A human run
states it on the first line; an agent run prints the JSON results document
instead, so check the directory you are in — two agent runs from different
scopes look alike. From the kit root a headless run executes nothing: it
prints the registered projects and exits non-zero — `cd` into the scope you
mean.

## HTTPS (Auto-TLS)

A WPI project can issue and renew its own Let's Encrypt certificates over HTTP-01
— no certificate files to manage, hot-swapped on renewal. The scaffold ships the
block commented out in `projects/<Name>/<Name>.Project.php`:

```php
secure: new AutoTLS(
   domains: ['example.com'],
   email: 'admin@example.com',
   staging: true, // validate with the staging CA first — flip to false for the real certificate
),
user: 'debian',   // demote workers from root (root is needed to bind 443 and 80)
group: 'debian',
```

Requirements:

- Start from a separate deployment whose complete executable PHP tree is
  root-controlled. Use this explicit form:
  `sudo /absolute/root-owned/php /absolute/root-owned/bootgly project <Name> start`.
  Binding `:443` and the HTTP-01 gate on `:80` needs it, and the workers demote
  immediately afterwards.
- `user`/`group` are mandatory here — Auto-TLS started as root without `user`
  refuses to boot rather than leave workers and writable TLS state owned by root.
  The scaffold writes `debian`; change it to the service account that owns the
  writable runtime state, while the executable deployment remains root-controlled.
- The domain must resolve to this host and `:80` must be reachable by the CA.
- Certificates and account keys live under `projects/<Name>/storage/security/tls/`.

Flow: boot with `staging: true`, confirm the staging certificate is issued, stop,
flip to `staging: false`, start again. Changing `domains` or `staging` derives a
new certificate store — expected, and the previous one is never reused.

Behind Cloudflare, HTTP-01 validates with the orange cloud on, even with
*Always Use HTTPS*. The one constraint: the zone must be **Full**, not
**Full (strict)**. Under strict, the origin's bootstrap self-signed certificate
makes the edge answer `526` before the challenge ever reaches the server, and
first issuance never completes — it looks like a hang with no visible cause.

## Database

`migrate`/`seed` read the project connection from
`projects/<Name>/configs/database/database.Config.php`. SQLite needs no server
— the shipped demos use it. Scratch projects don't have the config yet; create
it first:

```php
<?php

use Bootgly\API\Environment\Configs\Config;
use Bootgly\API\Environment\Configs\Config\Types;


return new Config(scope: 'database')
   ->Enabled->bind(key: 'DB_ENABLED', default: true, cast: Types::Boolean)
   ->Default->bind(key: 'DB_CONNECTION', default: 'sqlite')
   ->Connections
      ->SQLite
         ->Driver->bind(key: '', default: 'sqlite')
         ->Database->bind(key: 'DB_NAME', default: __DIR__ . '/../../database/app.sqlite')
         ->up()
      ->up();
```

(For MySQL, bind a `MySQL` connection with host/port/user/password keys —
see https://docs.bootgly.com/guide/database-dbal/overview.md.)

The workflow:

```sh
php bootgly project <Name> migrate create <name>   # scaffold database/migrations/<ts>_<name>.php (creates the dirs)
php bootgly project <Name> migrate status          # applied × pending × missing
php bootgly project <Name> migrate up [limit]      # apply pending migrations
php bootgly project <Name> migrate down <steps>    # revert the last <steps> migrations
php bootgly project <Name> seed create <name>      # scaffold database/seeders/<name>.php
php bootgly project <Name> seed list
php bootgly project <Name> seed run [name]         # run every seeder, or a single one
```

- Migrations are files returning `new Migration(Up:, Down:)` over the Schema
  Blueprint DSL: `$Schema->create('items', function (Blueprint $Table): void {
  $Table->add('id', Types::BigInteger)->generate()->constrain(Keys::Primary);
  })` — `Types::*`, `Keys::*`, `$Table->add(...)->limit()/->default`.
- Seeders return `new Seeder(Run: function (SQL $Database, Seed $Seed) {...})`
  — return one query, a list of queries, or null; keep the files return-only.
- Models (ORM) are plain classes mapped by attributes — `#[Table('items')]` on
  the class, `#[Key]`/`#[Column]` on properties — conventionally in
  `projects/<Name>/Models/`. Working reference shipped with the Web platform:
  `Web/projects/Demo/Tasks` (`Models/Task.php` + migration + seeder).
- `migrate sync` reconciles the migration history but asks for confirmation —
  interactive only; headless it aborts safely.
- Guides (Markdown): https://docs.bootgly.com/guide/database-dbal/overview.md,
  database-migrations, database-seeders, database-orm, database-queries,
  database-transactions, database-read-replicas (same URL pattern).

## Structure

```text
Bootgly/     framework (git submodule — read-only)
Console/     Console platform (optional submodule — read-only)
Web/         Web platform (optional submodule — read-only)
projects/    your applications, each a git repository of its own + Bootgly.projects.php (machine-managed registry)
scripts/     operational scripts
storage/     runtime data (logs, pids, cache)
```

Every resource dir above is gitignored by the kit — tests live PER PROJECT
(`projects/<Name>/tests/autoboot.php`, a `Suites` registry scaffolded by
`create`), and Composer dependencies live per project too
(`projects/<Name>/composer.json` + `vendor/`).

## Do not

- Do not commit to the kit repository — it is a delivery vehicle, not yours to
  version. Your projects under `projects/` are the repositories.
- Do not edit anything inside `Bootgly/`, `Console/` or `Web/` — they are
  pinned submodules; changes belong upstream.
- Do not hand-edit `projects/Bootgly.projects.php` — the registry is rewritten
  whole by `projects create/import`.
- Do not edit `projects/AGENTS.md`, `.agents/rules/` or the `bootgly-*` skills
  in `.agents/skills/` (at the kit root, in `projects/` or in
  `projects/<Name>/.agents/`) — `kit boot` rewrites them. Do not let a
  harness-specific, `*.local.md` or `*.override.md` instruction file (nor
  `/init`) shadow `AGENTS.md` in the kit root, `projects/` or a project: open
  any such file by instructing the agent to read and follow `AGENTS.md` in that
  directory first if it is not already in context.
- Do not add Composer packages for framework-core concerns (HTTP server,
  autoloading, testing, config, logging): Bootgly ships them natively.
- Do not install the framework through Composer. The kit delivers it as the
  pinned `Bootgly/` submodule, and the entrypoint prefers `vendor/autoload.php`
  when one exists — so a stray framework copy under `vendor/` would silently
  replace the version you pinned. Composer is still yours to use for your own
  project dependencies.

## Go deeper

- Documentation: https://docs.bootgly.com — the Guide (features), the Manual
  (per component) and the Testing book. Every page is also served as Markdown at
  `<page>/overview.md` (e.g. https://docs.bootgly.com/guide/database-migrations/overview.md),
  or start from https://docs.bootgly.com/llms.txt (index) and
  https://docs.bootgly.com/llms-full.txt (the whole corpus in one file).
- MCP: docs.bootgly.com ships an MCP server (streamable HTTP) at
  https://docs.bootgly.com/mcp — tools `search_bootgly` and `get_page_bootgly`
  for searching and fetching docs while you build; server card at
  https://bootgly.com/.well-known/mcp/server-card.json.
