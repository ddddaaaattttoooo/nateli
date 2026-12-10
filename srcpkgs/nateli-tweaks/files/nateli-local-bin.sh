# Per-user programs (AI tools, pip --user, cargo installs) in ~/.local/bin are found.
case ":$PATH:" in *":$HOME/.local/bin:"*) ;; *) PATH="$HOME/.local/bin:$PATH" ;; esac
