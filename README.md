# gitpeek

A tiny lazygit inspired diff viewer, built on [fzf](https://github.com/junegunn/fzf)

Requirements:

- bash 3.2+
- git
- fzf 0.71+ (`brew install fzf`)

| Key | Action |
| --- | --- |
| `j` `k` `g` `G`, arrows | move |
| `J` `K`, `PgUp` `PgDn`, mouse wheel over the diff | scroll the diff |
| `/` | filter files (`Enter` keeps the filter, `Esc` clears it) |
| `Tab`, `Ctrl-A` | mark a file, mark all shown |
| `Space` | stage or unstage the marked files, or the current one |
| `s` | search inside all diffs, `Enter` opens the file at that line |
| `c` | browse commits |
| `b` | switch to another local branch, uncommitted changes come along |
| `e` | edit |
| `d` | discard the current file, after a y/n prompt |
| `r` | refresh |
| `q`, `Esc` | quit |

Run `./test.sh` after changing the script.

<img width="900" alt="gitpeek" src="https://github.com/user-attachments/assets/758aed58-10bf-4e82-87b1-f99ae7267ae5" />
