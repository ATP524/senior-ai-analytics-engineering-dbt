# Homework

The module has two homeworks. Each one takes 2 to 4 hours. In the classes we build the **ticketing**
side of the project together; in the homeworks you build the **cashless** side on your own.

| | What you do | Do it after | Start from the tag | Instructions |
|---|---|---|---|---|
| Homework 1 | Declare a source, write staging models, facts and dimensions, tests and descriptions | Class 2 | `class-2-end` | `homework/homework-1.md` |
| Homework 2 | A macro, an incremental model, metrics | Class 4 | `class-4-end` | `homework/homework-2.md` |

The deadline of each homework is on the bootcamp platform.

## How to open a homework

The instructions are a file in the project, and they only exist from the tag where the homework
starts. So you start the homework first, and then you open the file:

```bash
git add -A                                  # save the work of your current branch first
git commit -m "My work from class 2"
git switch -c homework-1 class-2-end        # a new branch of your own, starting at the tag
dbt build                                   # the project must build before you change anything
```

Now open `homework/homework-1.md` in your editor. For Homework 2, do the same with `homework-2` and
`class-4-end`.

You always start from **our** tag, not from your own class branch. That way everybody starts from
the same project, and a mistake from class does not follow you into the homework. Homework 2 does
not depend on your Homework 1: you can do it even if your Homework 1 was not finished.

To read the instructions without switching, print the file from the tag:

```bash
git show class-2-end:homework/homework-1.md
```

On GitHub, the default view of the repository shows the `homework/` folder with both files.

## Rules for both homeworks

- **Work on your own branch, on your computer.** Commit as often as you like: a commit stays on your
  computer. Do not push to the course repository ([SETUP.md](SETUP.md), step 3, switches push off).
- **Use the file and model names the instructions give.** The reviewer looks for these names.
- **`dbt build` must finish with no errors.** Warnings are fine if you can explain them.
- **You submit one zip file on the bootcamp platform**, with exactly the files the instructions
  list, and with the folders kept. Not the whole project, not a pull request, not a link.
- **`target/run_results.json` is part of the zip.** It is the evidence that you ran the project. dbt
  rewrites it on every command, so run `dbt build` and create the zip immediately after.
- **Each homework has an `ANSWERS.md`** that you write: short answers about what you found and what
  you decided. The template is at the end of the instructions. Your decisions and your reasons count
  as much as your code.
- **You may use AI assistants.** You own what you submit: read it, run it, and check the numbers.
- **Never put a key, a passphrase or your `profiles.yml` in the zip.**

## If you are stuck

1. Read the error message from the top. dbt names the file and the line.
2. Look at the section "Things that often go wrong" in the instructions.
3. Look at how the same thing was done for the ticketing side in class.
4. Ask in the course channel. Post the message you see and the code around it, never a key or a
   passphrase.
