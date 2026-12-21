ROOT_DIR   := $(dir $(abspath $(lastword $(MAKEFILE_LIST))))
PKGS_DIR   := $(ROOT_DIR)packages/
SKILLS_REPO := $(abspath $(ROOT_DIR)../claude-skills)

.DEFAULT_GOAL := help

.PHONY: help update update-brew update-krew-indexes update-npm update-gems update-skills update-claude-skills update-claude-plugins check drift

help: ## Show available targets
	@grep -E '^[a-zA-Z_-]+:.*?## .*$$' $(MAKEFILE_LIST) | sort | awk 'BEGIN {FS = ":.*?## "}; {printf "\033[36m%-20s\033[0m %s\n", $$1, $$2}'

update: update-brew update-krew-indexes update-npm update-gems update-skills update-claude-skills update-claude-plugins ## Update all (brew, krew indexes, npm, gems, skills, Claude plugins)

update-brew update-krew-indexes update-npm update-gems: SHELL := /bin/bash

# Stage each list next to its destination so the final rename is atomic.
begin_package_update = set -eo pipefail; tmp=$$(mktemp "$$dest.XXXXXX"); trap 'rm -f "$$tmp"' EXIT;
finish_package_update = chmod 644 "$$tmp"; mv -f "$$tmp" "$$dest"

update-brew: ## Dump installed Homebrew packages → packages/Brewfile
	@echo "Updating packages/Brewfile..."
	@dest="$(PKGS_DIR)Brewfile"; $(begin_package_update) \
		brew bundle dump --force --no-describe --file="$$tmp"; \
		$(finish_package_update)
	@echo "Done."

update-krew-indexes: ## Dump custom krew indexes → packages/krew-indexes.txt (skips 'default')
	@dest="$(PKGS_DIR)krew-indexes.txt"; $(begin_package_update) \
		{ \
			echo '# Custom krew indexes: <name> <git url>'; \
			echo '# brew bundle only runs `kubectl krew install <name>`, it never adds an index.'; \
			echo '# Any Brewfile entry prefixed `<index>/` needs its index registered first.'; \
			kubectl-krew index list | awk 'NR > 1 && $$1 != "default" {print $$1, $$2}' | sort; \
		} > "$$tmp"; \
		$(finish_package_update)
	@echo "Done."

update-npm: ## Dump global npm packages → packages/npm.txt
	@dest="$(PKGS_DIR)npm.txt"; $(begin_package_update) \
		npm list -g --depth=0 --json | python3 -c "import json,sys; [print(k) for k in sorted(json.load(sys.stdin).get('dependencies',{})) if k != 'npm']" > "$$tmp"; \
		$(finish_package_update)
	@echo "Done."

update-gems: ## Dump installed gems → packages/gems.txt (skips stdlib default: gems)
	@dest="$(PKGS_DIR)gems.txt"; $(begin_package_update) \
		gem list --local | python3 -c "import re,sys; [print('{} --version {}'.format(m.group(1),v)) for line in sys.stdin for m in [re.match(r'^(\S+) \((.+)\)',line.strip())] if m for v in [m.group(2).split(',')[0].strip()] if not v.startswith('default:')]" | sort > "$$tmp"; \
		$(finish_package_update)
	@echo "Done."

update-skills: ## Fetch latest SKILL.md from upstream sources in the claude-skills clone (one commit per updated skill)
	@$(MAKE) -C $(SKILLS_REPO) update-skills

update-claude-skills: ## Reinstall each skillfish-managed skill from upstream → re-bundle packages/skillfish.json
	@$(ROOT_DIR)scripts/update-claude-skills.sh
	@npx -y skillfish@latest bundle --global
	@cp "$(HOME)/skillfish.json" "$(PKGS_DIR)skillfish.json"
	@# skillfish bundle emits no trailing newline: normalize it so the file stops showing up as dirty
	@[ -z "$$(tail -c 1 "$(PKGS_DIR)skillfish.json")" ] || echo "" >> "$(PKGS_DIR)skillfish.json"
	@echo "Done."

update-claude-plugins: ## Refresh plugin marketplaces, then update each marketplace-backed Claude plugin
	@claude plugin marketplace update
	@claude plugin list --json | python3 -c "import json,sys; [print(p['id']) for p in json.load(sys.stdin) if not p['id'].endswith('@skills-dir')]" | \
		while read -r id; do claude plugin update "$$id" || echo "WARN: $$id failed to update" >&2; done
	@echo "Done. Restart Claude Code to load the new versions."

check: ## Show skills diffs in the claude-skills clone without modifying files (dry-run)
	@$(MAKE) -C $(SKILLS_REPO) check

drift: ## Check drift between the repo and the files deployed in ~
	@"$(ROOT_DIR)scripts/check-drift.sh"
