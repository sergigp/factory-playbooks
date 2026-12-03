TARGET := $(HOME)/.factory/playbooks

.PHONY: install uninstall

# Links each set of playbooks/ into ~/.factory/playbooks. Re-run after adding a set.
install:
	@if [ -L "$(TARGET)" ]; then rm "$(TARGET)"; fi
	mkdir -p "$(TARGET)"
	stow --dir=. --target="$(TARGET)" --restow playbooks

uninstall:
	stow --dir=. --target="$(TARGET)" --delete playbooks
