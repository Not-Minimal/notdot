# The following lines were added by Docker Desktop to add commands to your PATH.
fish_add_path "$HOME/.docker/bin"
# End of Docker Desktop section.

# Rust: rustup de Homebrew es keg-only; ~/.cargo/bin tiene lo que instales con cargo install
fish_add_path -g /opt/homebrew/opt/rustup/bin $HOME/.cargo/bin

starship init fish | source
if status is-interactive
    # Commands to run in interactive sessions can go here
    zoxide init fish | source
end

# Added by OrbStack: command-line tools and integration
# This won't be added again if you remove it.
source ~/.orbstack/shell/init2.fish 2>/dev/null || :
direnv hook fish | source
