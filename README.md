# install stow
```
sudo apt install stow
```

# apply stow
```
git clone ${GITURL}
cd dotfiles
stow bash
```

# LLM coding agents

From the dotfiles checkout:

```sh
stow --no-folding -t "$HOME" llm
```

`--no-folding` keeps client directories in your home directory so generated
state, logs, and credentials do not land in the checkout. If Stow reports a
conflict with an existing file, move it aside before retrying. Keep local
credentials and private overrides outside the checkout.

Edit `llm/.config/llm/AGENTS.md` once to update all clients. The package
links these default paths to that same file:

| Client | Global instructions |
| --- | --- |
| [Claude Code](https://code.claude.com/docs/en/memory) | `~/.claude/CLAUDE.md`. Claude settings, keybindings, and status line stay in `.claude`. |
| [OpenAI Codex](https://developers.openai.com/codex/guides/agents-md) | `~/.codex/AGENTS.md`. A local `AGENTS.override.md` takes precedence. |
| [Mistral Vibe](https://docs.mistral.ai/vibe/code/cli/agents) | `~/.vibe/AGENTS.md`. |
| [OpenCode](https://opencode.ai/docs/rules/) | `~/.config/opencode/AGENTS.md`. OpenCode can use [DeepSeek as a provider](https://api-docs.deepseek.com/quick_start/agent_integrations/opencode/). |

`AGENTS.md` is a common instructions format, not a universal config directory.
The client loads it, not the model. This setup does not configure providers or
change instructions in the ChatGPT, Claude, Mistral, or DeepSeek websites.

If you previously ran `stow claude`, run `stow -D -t "$HOME" claude` from the
old checkout **before updating**, then install `llm`. If `~/.claude` is a symlink
to the old package directory, check that directory for local state before
unstowing and restore any files you need to a real `~/.claude` directory.

# glab-write

Run one `glab` command with a GitLab write token. The default glab token stays
read-only. The write token is stored gpg-encrypted and unlocked on demand. The
unlock lasts 30 min and applies to all sessions.

```
  claude agent: glab-write mr create ...
                  |
                  v
  gpg via tmux server
    password cached:  silent decrypt
    else:             tmux popup asks password   <- you, or Ctrl-C to deny
                  |  named pipe (memory only)
                  v
  GITLAB_TOKEN=<write token> glab mr create ...
```

Requires `glab`, `gpg`, `tmux`. Run Claude Code inside tmux.

## 1. Install the script and the gpg-agent config
```
stow glab
mv ~/.gnupg/gpg-agent.conf ~/.gnupg/gpg-agent.conf.orig   # if it exists
stow gnupg
gpgconf --reload gpg-agent
```
`gnupg/.gnupg/gpg-agent.conf` sets the password cache to 30 min. This applies
to all gpg keys, including commit signing.

## 2. Read-only token (default)
In GitLab, open User Settings → Access tokens. Create a token with scope
`read_api`. Then:
```
glab auth login --hostname gitlab.inify.com   # paste the token at the hidden prompt
glab config set host gitlab.inify.com
```

## 3. Write token (encrypted)
Create a second token with scope `api`. Then:
```
 read -rsp 'Token: ' t && echo && printf '%s' "$t" | tr -cd '[:alnum:]_.-' | gpg --symmetric --pinentry-mode loopback --yes -o ~/.config/glab-write.gpg; unset t
chmod 600 ~/.config/glab-write.gpg
```
- `Token:`: paste only the token. It does not show on screen.
- `Enter passphrase:`: choose the unlock password.
- The leading space keeps the line out of history (`HISTCONTROL=ignoreboth`).
- `tr` removes paste noise, such as `\r` or bracketed-paste escapes.

Check the file without showing the token:
```
gpg -q -d ~/.config/glab-write.gpg | cut -c1-6                      # glpat-
gpg -q -d ~/.config/glab-write.gpg | tr -d '[:alnum:]_.-' | od -c   # only "0000000"
```

## 4. Test
```
gpgconf --reload gpg-agent   # lock
glab-write api user          # popup asks password, prints your user
glab-write api user          # no popup: cached
```

## Use
- `glab ...`: read-only token.
- `glab-write ...`: write token; asks password if locked.
- `gpgconf --reload gpg-agent`: lock now.

## Limits
- While unlocked, the agent can run write commands without asking.
- The agent runs as your user. While unlocked, it can decrypt the token itself.
  `permissions.deny` in `llm/.claude/settings.json` only blocks Claude's Edit
  tool on the script.

## Troubleshooting
- `command not found`: `stow glab`.
- `needs tmux`: start Claude inside tmux.
- `invalid header field value for "Private-Token"`: bad characters in the
  stored token. Repeat step 3.
- `401 Unauthorized`: token wrong, expired or revoked. New token, step 3.
- Request goes to `gitlab.com`: `glab config set host gitlab.inify.com`.
