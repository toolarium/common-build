# cb-remote

Runs `cb` on a remote Linux computer over ssh. The sources are copied there, the output is shown as if the build ran locally, and the `build` folders are copied back. This takes the load of compiling and testing off the local computer.

Available as `cb-remote` (shell) and `cb-remote.bat` (Windows batch, starts the shell script in the Git Bash).

## Quick Start

**With environment variables** (recommended): set `CB_REMOTE_ENABLED=true` and `CB_REMOTE_HOST` once, see [Environment variables](#environment-variables). Then you only call this in the project, without `--host`:

```bash
cb-remote
```

**Without environment variables**: name the computer in each call.

```bash
cb-remote --host user@linuxbox

# With another ssh port than 22
cb-remote --host user@linuxbox:2222
```

`cb-remote` builds the **staged** files. Add `-w` (or `--worktree`) to build all local files, also not staged and untracked ones:

```bash
cb-remote -w
```

More examples, with the environment variables set:

```bash
# Only the tests, or a single test class
cb-remote -w test
cb-remote -w test --tests "UnitTest"

# Compile only
cb-remote -w -x test -x javadoc -x htmlDependencyReport -x checkstyleMain -x checkstyleTest

# Do not copy the build folders back
cb-remote --no-copy

# Stop the Gradle processes on the remote computer
cb-remote --stop
```

The options of `cb-remote` (`-w`, `--host`, `--no-copy`) come first, everything after them is passed to `cb`.

## Setup

1. **Access with a key**: the remote computer must accept your ssh key, a password is not enough if nobody can type it in.

   ```bash
   ssh-copy-id -p 2222 user@linuxbox
   ssh -p 2222 user@linuxbox
   ```

   The first login also confirms the host key of the computer.
2. **Software on the remote computer**: `git` and the common-build, installed with `cb-install`. Java, Gradle and other tools are installed by `cb`.
3. **Private repositories**: if the build needs credentials, set them up on the remote computer; they are not copied.
4. **Local environment variables**: see the next section.

## Environment variables

| Variable | Description | Default |
|---|---|---|
| `CB_REMOTE_ENABLED` | `true` switches the remote build on. With any other value `cb-remote` runs `cb` locally. | `false` |
| `CB_REMOTE_HOST` | The remote computer, `user@linuxbox` or with a port `user@linuxbox:2222`. If it is not set, `cb-remote` runs `cb` locally. | *(unset)* |
| `CB_REMOTE_PATH` | Folder on the remote computer, relative to the home folder. | `cb-remote` |
| `CB_REMOTE_SSH` | The ssh command, e.g. `ssh -i ~/.ssh/build_key`. | `ssh` |

**Linux, macOS, Git Bash**: for the current shell, or in `~/.bashrc` (zsh: `~/.zshrc`) to keep them:

```bash
export CB_REMOTE_ENABLED=true
export CB_REMOTE_HOST=user@linuxbox:2222
```

**Windows**: keep them for the user, then open a new terminal. They also apply to the Git Bash.

```bat
setx CB_REMOTE_ENABLED true
setx CB_REMOTE_HOST user@linuxbox:2222
```

**Switch it off**: set `CB_REMOTE_ENABLED=false` or unset it. `cb-remote` then runs `cb` locally.

**Colors**: the output is colored in a terminal, but not in a pipe or file. `NO_COLOR=1` switches the colors off, `CLICOLOR_FORCE=1` always on.

`--host` builds remotely also without `CB_REMOTE_ENABLED`.

### Variables of the build

**Passed on**: these variables control a single build. If they are set locally, the local value is used, otherwise the value of the remote computer, if there is one.

| Variable | Effect | Needed on the remote computer |
|---|---|---|
| `CB_INTEGRATION_ENABLED` | `true`: run the integration tests in every build, `false`: never run them. | Access to the test systems |
| `CB_VULNERABILITY_SCANNER_ENABLED` | `true` or `false`: switch the vulnerability scan on or off. | trivy (`cb --install trivy`) |
| `CB_VULNERABILITY_SCANNER_ABORT` | `false`: report findings as warnings, the build does not fail. | |
| `CB_BUILD_ALWAYS_DOCKER_IMAGE` | `true`: build the container image in every build. | Docker |
| `ENV_NAME` | Testing projects (Playwright): name of the environment to test, e.g. `int`. Without `ENV_NAME` and `BASE_URL`, it is `http://localhost:8080` on the remote computer. | Access to this environment |
| `BASE_URL` | Testing projects: address to test, instead of `ENV_NAME`. `localhost` is the remote computer. | Access to this address |
| `TESTCASE` | Testing projects: run only the tests whose name matches this regular expression. | |

```bash
CB_INTEGRATION_ENABLED=true cb-remote -w
ENV_NAME=int TESTCASE="has title" cb-remote -w test
```

**Not passed on**: these variables belong to the installation of a computer. The remote computer has its own installation, so set them there if you need them, e.g. in `~/.bashrc`.

| Variable | Meaning | Why it is not passed on |
|---|---|---|
| `CB_CUSTOM_CONFIG` | Git URL of the organization config. | The remote installation loads and caches its own copy, and needs its own access to the URL. |
| `COMMON_GRADLE_BUILD_URL` | Other location of the common-gradle-build, e.g. `file://` for local tests. | A local path does not exist on the remote computer. |
| `COMMON_GRADLE_BUILD_CACHE` | Folder of the installed common-gradle-build versions, default `~/.gradle/common-gradle-build/`. | As above; the remote installation defines the version used. |
| `COMMON_GRADLE_BUILD_HOME` | Folder with the configuration of the organization. | As above. |
| Credentials | Access to repositories and test systems. | They are never copied. |

Without its own `CB_CUSTOM_CONFIG`, the remote computer can also select the organization config by the git URL of the project, as locally, with the file `~/.common-build/conf/.cb-custom-config`. `cb-remote` passes on this URL without user and password.

All variables that are not listed here are not passed on either.

## Stop Gradle

Gradle keeps running after a build, so that the next one is faster. As `cb --stop` does locally, this ends it on the remote computer and frees the memory:

```bash
cb-remote --stop
```

- Nothing is copied or built, the local and remote `build` folders stay as they are.
- It stops **all** Gradle processes of this user with the same Gradle version, also those of other projects. A running build is aborted.
- Call it in a project that was already built remotely, otherwise there is nothing to stop.
- If the remote build is not switched on, it stops the local ones.

## Integration tests

`cb-remote -w integration` runs them on the remote computer, the reports are copied back to `build/reports/junit-integration`.

- `localhost` is the remote computer: databases and services the tests need must be reachable from there.
- Tests that start containers need Docker on the remote computer.
- Set the credentials of test systems on the remote computer.

## What happens

1. Git packs the staged files, or with `--worktree` all local files that git does not ignore. Nothing is committed, pushed or stashed, and what is staged does not change.
2. The files are copied to `~/cb-remote/<number>/<project name>`. Sources of the previous build are removed, the build output stays there, so that later builds are faster.
3. `cb` runs there with your parameters. Remote paths in the output are replaced by the local ones.
4. The `build` and `target` folders of the project and its modules are copied back, also after a failed build. A module is a folder with a `src` folder or a build file; other folders are reported and not copied.
5. `cb-remote` returns the exit code of `cb`.

The `<number>` is a checksum (`cksum`) of the name of the local computer and the full local path of the project. It is always the same for the same project folder, so the next build finds its previous output. Two computers, or two copies of a project in different folders, get different numbers and don't disturb each other. If the project is moved or renamed locally, it gets a new folder; the old one stays on the remote computer and can be deleted there.

The local `build` folders are **replaced**, but only if git ignores everything in them. Otherwise they are kept, and `cb-remote` reports it and returns 1; use `--no-copy` in such a project.

## Limits

- Release, publish and deploy tasks are refused, also any other task with such a word in its name and short names that can mean one of them or upload, e.g. `aP`. `--new`, `--setenv`, `--explore`, `--install` and `--update` are refused too. This also applies if `cb-remote` builds locally; use `cb` for them.
- The git history is not copied: the build shows an empty commit.
- Git submodules and files with the git attribute `export-ignore` are not copied.
- Container images (`cb dockerBuild`, `CB_BUILD_ALWAYS_DOCKER_IMAGE=true`) need Docker on the remote computer and stay there. The vulnerability scan needs trivy there (`cb --install trivy`).
- One build per project at the same time.
- The exit codes 90 and 255 of `cb` are returned as 1.

## Troubleshooting

| Message | Solution |
|---|---|
| `Local build, a remote build needs ...` | Set both variables; on Windows open a new terminal after `setx`. |
| `Connection to ... failed or was lost` | Test the login with `ssh`. Without a terminal, ssh can't ask for a password or a new host key. |
| `cb not found on the remote computer` | Install the common-build there and log in once to test `cb`. |
| `Not staged changes are not built` | Stage the changes or use `--worktree`. |
| `Another remote build of this project is running` | Wait until it has ended. |
| `The remote folder ... was not created by cb-remote` | Check the folder, then remove it or set another `CB_REMOTE_PATH`. |
