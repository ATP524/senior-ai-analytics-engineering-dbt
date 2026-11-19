# Setup guide

Do this **before Class 1**. It takes 20 to 30 minutes. At the end, the command `dbt debug` must say
that the connection works.

You do these seven steps:

1. [Check what you need](#1-what-you-need)
2. [Install dbt](#2-install-dbt)
3. [Get the project](#3-get-the-project)
4. [Get a Snowflake key pair](#4-get-a-snowflake-key-pair)
5. [Create your profile](#5-create-your-profile)
6. [Check the connection](#6-check-the-connection)
7. [Set up your editor (optional)](#7-set-up-your-editor-optional)

If a step fails, see [When something goes wrong](#when-something-goes-wrong) at the end.

## 1. What you need

- **A terminal.** macOS: Terminal. Linux: your terminal. Windows: PowerShell, and **Git Bash** for
  one step (it is installed together with Git for Windows).
- **Git.** Check with `git --version`. If it is missing: https://git-scm.com/downloads
- **Your Snowflake user** from the bootcamp, and the account, role, warehouse and database names. They
  are the same ones you used in the earlier weeks.

You do **not** need Python to run dbt.

## 2. Install dbt

We use **dbt v2**. It is one program, installed with one command.

macOS and Linux:

```bash
curl -fsSL https://public.cdn.getdbt.com/fs/install/install.sh | sh -s -- --update
```

Windows (PowerShell):

```powershell
irm https://public.cdn.getdbt.com/fs/install/install.ps1 | iex
```

Then **close the terminal and open a new one**, and check:

```bash
dbt --version
```

You must see a version that starts with `2.`, for example `dbt 2.0.14`.

To update dbt later: `dbt system update`.

### If you see a version that starts with 1

You have **dbt Core** from an earlier week or another course, and your terminal finds it first.
The project of this module does not run on it. Do one of these:

- **You are inside a Python virtual environment** (your prompt starts with something like `(venv)`):
  leave it with `deactivate`, open a new terminal, and check `dbt --version` again.
- **You installed dbt Core with pip and do not need it any more**: remove it, then open a new
  terminal.

  ```bash
  python -m pip uninstall dbt-core dbt-snowflake
  ```

- **You need to keep dbt Core** (macOS and Linux): the installer also created the command `dbtf`,
  which always runs dbt v2. Use `dbtf` wherever this module says `dbt`.

To see every `dbt` your terminal can find, in the order it uses them: `which -a dbt` (macOS, Linux)
or `where.exe dbt` (Windows).

## 3. Get the project

Clone the course repository:

```bash
git clone https://github.com/DataExpert-io/senior-ai-analytics-engineering-dbt.git
cd senior-ai-analytics-engineering-dbt
git remote set-url --push origin no_push
git switch -c my-class-1 class-1-start
```

The third line switches **push** off for this repository: from now on `git push` stops with an error
on your computer, so you cannot send anything to the course repository by mistake. `git fetch` and
`git commit` still work.

The last line creates a branch of your own that starts at the first checkpoint, the tag
`class-1-start`. You do the same at the start of every class, with another tag. The
[README](README.md#the-command-for-each-class) lists the command for each class, and
[CHECKPOINTS.md](CHECKPOINTS.md) shows how to move between the tags.

Keep your work on your own local branches. Commit as often as you like: a commit stays on your
computer. If you want your work on GitHub, fork the repository to your own account, add the fork as
a second remote (`git remote add mine <the URL of your fork>`) and push there (`git push mine <branch>`).

## 4. Get a Snowflake key pair

We connect to Snowflake with a **key pair**: a private key file that stays on your computer, and a
public key that you give to the bootcamp platform. There is no password.

### You already have a key pair from an earlier week

Use it. You need two things: the **full path** of the private key file (usually named `rsa_key.p8`)
and its **passphrase**. Go to step 5.

### You do not have one

Create a folder for the key **outside the project folder**, and generate the pair there.
On Windows, run these commands in **Git Bash**, not in PowerShell.

```bash
mkdir -p ~/.snowflake
cd ~/.snowflake
openssl genrsa 2048 | openssl pkcs8 -topk8 -v2 des3 -inform PEM -out rsa_key.p8
```

The command asks for a **passphrase**, twice. Choose one that contains letters, not only digits, and
remember it. Nothing appears on the screen while you type; that is normal.

Now create the public key. The command asks for the same passphrase.

```bash
openssl rsa -in rsa_key.p8 -pubout -out rsa_key.pub
```

You now have two files in `~/.snowflake`:

| File | What it is | Who sees it |
|---|---|---|
| `rsa_key.p8` | The private key | Only you. Never share it, never commit it |
| `rsa_key.pub` | The public key | You paste it into the bootcamp platform |

Show the public key and copy it:

```bash
cat rsa_key.pub
```

On the bootcamp platform, open the **Credentials** tab and paste the public key there. If the page
asks for the key without the first and last lines (`-----BEGIN PUBLIC KEY-----` and
`-----END PUBLIC KEY-----`), copy only the lines between them.

Find the full path of the private key. You need it in the next step.

```bash
pwd
```

- macOS: something like `/Users/you/.snowflake`, so the file is `/Users/you/.snowflake/rsa_key.p8`.
- Linux: `/home/you/.snowflake/rsa_key.p8`.
- Windows: Git Bash shows `/c/Users/you/.snowflake`. In the profile, write it as
  `C:/Users/you/.snowflake/rsa_key.p8`, with forward slashes.

## 5. Create your profile

The profile tells dbt how to connect. It lives in a file named `profiles.yml` in the project folder.
Git ignores this file, so it never leaves your computer.

In the project folder, copy the example:

```bash
cp profiles.example.yml profiles.yml
```

(Windows PowerShell: `Copy-Item profiles.example.yml profiles.yml`)

Open `profiles.yml` in your editor and replace every `<...>`:

| Line | What to write |
|---|---|
| `account` | The Snowflake account of the bootcamp |
| `user` | Your Snowflake username |
| `private_key_path` | The **full path** of your `rsa_key.p8` from step 4 |
| `private_key_passphrase` | Your passphrase, **inside the quotes** |
| `role`, `warehouse`, `database` | The ones of the bootcamp |
| `schema` | Your Snowflake username. This is your personal schema: everything you build lands there |

## 6. Check the connection

In the project folder:

```bash
dbt debug
```

The last lines must say that the connection test is **OK**. Then build the project once:

```bash
dbt build
```

It builds one model, `stg_ticketing__festivals`, as a view in your schema, and finishes with no
errors. **You are ready for Class 1.**

### If `dbt debug` fails

Read the error message first. These are the common ones.

| The message says | Cause | Fix |
|---|---|---|
| `Private key file not found` | The path to the key is wrong or relative | Write the **full path** in `private_key_path`, for example `/Users/you/.snowflake/rsa_key.p8` or `C:/Users/you/.snowflake/rsa_key.p8` |
| `incorrect password` | The passphrase is not the one of this key file | Check `private_key_passphrase`. If you forgot it, generate a new key pair |
| `private_key_passphrase: invalid type: integer` | The passphrase has only digits and dbt reads it as a number | Put it in quotes: `private_key_passphrase: "123456"`. If you read it from an environment variable, quotes do not help: generate a new key pair with a passphrase that contains letters |
| `Network policy is required` | You are connecting with a password or a token | Use the key pair, as in `profiles.example.yml` |
| The key is found and opened, but Snowflake refuses the login | The public key on the platform is not the pair of this private key, or `user` is wrong | Add the public key of **this** pair on the bootcamp platform again, and check `user` |

A safe setup, if you want to start again:

1. Generate a new key pair with a passphrase that contains letters, not only digits.
2. Keep the private key **outside this project folder**, for example in a `.snowflake` folder in your
   home folder.
3. Add the public key to your account on the bootcamp platform.
4. Write the full path of the private key in `private_key_path`.

## 7. Set up your editor (optional)

In class we use VS Code with the official dbt extension. It shows the lineage of your models, the
compiled SQL and errors while you type.

1. In VS Code, Cursor or Windsurf, install the extension named **dbt**, published by **dbt Labs**
   (id `dbtLabsInc.dbt`). This is not "dbt Power User". If you have dbt Power User from an earlier
   week, disable it for this project, so that two extensions do not do the same job.
2. Open **this project folder** as the workspace (File > Open Folder), the folder that contains
   `dbt_project.yml`. Do not open a parent folder.
3. Make sure `dbt debug` passes in the terminal first. The extension uses the same `profiles.yml`.
4. The extension shows a "Sign in" step. Signing in is optional: it is only needed for features of the
   dbt platform, which we do not use. Lineage, compile and run work without it.

If `dbt debug` works in the terminal but the extension cannot connect, check that `profiles.yml` is in
this folder and that the values are written in the file. If your `profiles.yml` reads environment
variables, the editor may not see them when you open it from an icon: open it from a terminal with
`code .` instead.

You can do everything in this module with any editor and the terminal. The extension is a convenience.

## Later in the module

- **Class 4 and Homework 2** use one more tool, MetricFlow. Install it before Class 4: see
  [MetricFlow](#metricflow-class-4-and-homework-2) below.
- **The Airflow example** from Class 3 is optional. It needs Docker Desktop and the Astro CLI, which
  you installed in the Airflow week. The steps are in `airflow/README.md` (from `class-3-end`).
- **Homework:** how to start one and what to submit is in [HOMEWORK.md](HOMEWORK.md).
- **AI assistants** are optional. If you use Claude Code,
  [SCENARIO.md](SCENARIO.md#ai-assistants-optional) lists what we show in class.

## MetricFlow (Class 4 and Homework 2)

In Class 4 we define metrics and query them with **MetricFlow**, a command line tool named `mf`.
dbt v2 does not include it, so you install it once. You need it for Homework 2.

1. Install `uv`, a tool that installs Python programs without you managing Python yourself.

   macOS and Linux:

   ```bash
   curl -LsSf https://astral.sh/uv/install.sh | sh
   ```

   Windows (PowerShell):

   ```powershell
   powershell -ExecutionPolicy ByPass -c "irm https://astral.sh/uv/install.ps1 | iex"
   ```

   Close the terminal and open a new one.

2. Install MetricFlow with the Snowflake adapter:

   ```bash
   uv tool install "dbt-metricflow[dbt-snowflake]"
   ```

3. Check it, from this project folder:

   ```bash
   dbt parse
   mf list metrics
   ```

   From the checkpoint `class-4-end` on, the second command lists the metrics of the project.

How the two tools work together: `dbt parse` reads your YAML and writes a file in `target/`. `mf`
reads that file, and it connects to Snowflake with the same `profiles.yml` as dbt. So run `mf` from
this folder, and run `dbt parse` again after every change to the YAML.

Things to know:

- **`mf` prints many Python warnings before each result.** They are harmless.
- **dbt prints "Skipping semantic manifest validation".** Expected: that check only runs on the dbt
  platform. `mf validate-configs` does the same check locally.
- **If `mf` starts another program**, you probably have TeX installed, which has its own `mf`
  (Metafont). Check with `which mf` (macOS, Linux) or `where mf` (Windows). The one you want is in
  the folder where `uv` installs tools; `uv tool dir --bin` shows it. Call it with its full path, or
  create an alias.
- **If you have dbt Core from earlier weeks**, it does not matter here: `uv` keeps MetricFlow in its
  own environment.

## When something goes wrong

| What you see | What to do |
|---|---|
| `dbt: command not found` | Close the terminal and open a new one. If it is still not found, run the install command of step 2 again and read its last lines: it prints the folder that must be on your PATH |
| `dbt --version` shows `1.x` | See "If you see a version that starts with 1" in step 2 |
| `openssl: command not found` on Windows | You are in PowerShell. Open Git Bash |
| `dbt debug` fails | Read the message, then look it up in [If `dbt debug` fails](#if-dbt-debug-fails), in step 6. The usual causes: the key path is not the full path, the passphrase is wrong or has no quotes, or the public key on the platform is not the pair of this private key |
| You pushed a private key to GitHub by mistake | Generate a new key pair (step 4) and replace the public key on the bootcamp platform. Deleting the file from the repository is not enough |

Still stuck: post the **message** you see (never your key or passphrase) in the course channel.
