# Boo zZz 👻

A little ghost that lives in your terminal prompt. It watches you type, reacts to what happens, naps when you're quiet, and can ask Claude for help when you're stuck.

![Boo reacting to commands](assets/demo.gif)

<sub>Illustration, drawn with the real ghost code.</sub>

- **An input box** around your prompt, with Boo sitting on the left
- **50 moods** that follow your commands: proud when you commit, shocked when something fails, worried when you type `rm -rf`
- **An animated ghost inside the box** in [Ghostty](https://ghostty.org), drawn with a shader. Other terminals get a text version, like `\(^ ^)/`
- **Help when you ask for it** with `boo why`, `boo idea` or any question, through [Claude Code](https://claude.com/claude-code)

## Install

You need zsh 5.3 or newer.

```bash
git clone https://github.com/yasharthbajpai/Boo-zZz-.git
cd Boo-zZz-
./install.sh
```

Then open a new terminal. If you use Ghostty, restart it.

The installer copies Boo to `~/.config/boo` and adds a small marked block to the end of your `.zshrc` and, if you use Ghostty, its config. It keeps a copy of each file it changes, ending in `.before-boo`. Those copies stay on your computer, so treat them as private if your `.zshrc` holds passwords or keys.

To update, run `git pull` and `./install.sh` again. To remove Boo, run `./install.sh --uninstall`.

## Commands

| Command | What it does |
|---|---|
| `boo why` | Explain the last command, and how to fix it if it failed |
| `boo idea` | Suggest what to do next in this folder |
| `boo how do I find big files?` | Ask anything |
| `boo pet` | Pet the ghost |
| `boo moods` | List all 50 moods |
| `boo mood party` | Show a mood |
| `boo name Casper` | Rename your ghost |
| `boo off` / `boo on` | Hide or show the ghost on the left |
| `boo help` | Show this list |

If a question has an apostrophe, put it in double quotes: `boo "what's a symlink?"`

![All 50 moods](assets/moods.png)

## Privacy

Boo contacts Claude **only** when you run `boo why`, `boo idea` or ask a question. Everything else happens on your computer.

| Command | What is sent |
|---|---|
| `boo why` | Your last command, its exit code and the folder's name |
| `boo idea` | The folder's name, up to 40 file names and your last 10 commit titles |
| `boo <question>` | Your question |

Boo hides common kinds of passwords and keys before sending, but it **can't catch everything**. Don't use `boo why` after a command that contains a secret.

Answers use your own Claude Code login and count toward your usage. Boo can't see a command's output, and it never runs commands for you.

## Settings

Set these in `.zshrc`, above Boo's block:

```zsh
BOO_MODEL=sonnet   # Claude model for answers (default: haiku)
BOO_NAP=60         # quiet seconds before a nap (default: 30)
BOO_DISABLE=1      # don't load Boo
```

The Ghostty ghost's size, position and nap time are at the top of `~/.config/boo/ghost.glsl`. Running the installer again replaces that file.

For the dark, see-through look, add this to your Ghostty config:

```
theme = GitHub Dark Default
background-opacity = 0.82
background-blur = 20
```

## Good to know

- **Prompt themes:** with [Powerlevel10k](https://github.com/romkatv/powerlevel10k), Boo keeps your segments and style, but uses only the first line of a multi-line prompt. Any other prompt theme is replaced by Boo's own simple prompt.
- **Finished commands** shrink to one line, to keep your history tidy.
- **The animated ghost hides** while a command runs, or when your typing needs the space.
- **Tested on** macOS with Ghostty 1.4, and with VS Code's shell integration in a simulated terminal. Other terminals and Linux should work but haven't been tested.

## How the ghost knows what's going on

`boo.zsh` picks a mood and hides its number in tiny, invisible changes to two rarely used palette colours. `ghost.glsl`, a Ghostty custom shader, reads those colours and draws the matching ghost inside the box.

## License

[MIT](LICENSE)
