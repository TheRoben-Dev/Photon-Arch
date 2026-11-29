# Migrations

`photon-migrate` applies changes that a file update cannot express: renaming a service, moving a setting, enabling a new unit, re-applying a theme.

## How it runs

| Scope | When | As | State file |
|---|---|---|---|
| system | After every pacman transaction (`zz-photon-migrate.hook`) | root | `/var/lib/photon/migrate/system.state` |
| user | At each login (`photon-migrate.service`, a systemd user unit enabled for all users) | the user | `~/.local/state/photon/migrate/user.state` |

Migrations live in `/usr/share/photon/migrations/{system,user}/` as executable `NNNN-name.sh` files and run in number order. Any package may ship migrations there. In this repository they are under `packages/photon-migrate/migrations/`.

`photon-migrate --status` lists what is applied and what is pending.

## Rules for writing one

1. **Idempotent.** It may run more than once (after a failure, or on a system whose state file was lost). Check before changing.
2. **Never edited after release.** A released migration has already run on installed systems. To change behaviour, add a new migration.
3. **Numbers only go up.** Take the next free number in that scope.
4. **Small and logged.** Exit non-zero on failure and print why. Output goes to the journal: `journalctl -t photon-migrate`.
5. **No user data in system migrations**, and no root assumptions in user migrations.

## Failure behaviour

The first failing migration stops the run. It is not marked applied, later migrations do not run, and the next run tries again. A failed system migration shows as an error at the end of the pacman transaction. The packages are already installed at that point, so the way back is the pre-transaction snapshot (from M3).

## Testing

CI builds the next version with an extra test migration, upgrades a clean system to it and checks that the migration ran exactly once, and separately checks the failure and retry behaviour. From M3 the full set also runs against an image of the previous release.
