# Forge-Agnostic Delivery Protocol (Step 7)

Run Step 7 only after the integration worktree is clean, everything is committed, and Step 6 verification passed.

---

## 1. New PR/MR Mode (Default)

1. **Push and open a Draft PR/MR** (default; omit `--draft` only when the repo profile or user explicitly requests ready-for-review) from the integration worktree:
   - If the repo profile names a dedicated new-PR/MR command, read and follow it.
   - If the repository has no `origin` remote (local-only repo), skip pushing, save the complete PR/MR title and body to `<SCRATCH>/mr_description.md`, and report the local integration branch name.
   - Otherwise push the branch (`git push -u origin <branch>`) and open a **Draft** PR/MR against the base branch using the available forge CLI:
     - **GitHub (`gh`):**
       ```bash
       gh pr create --draft --base <base-branch> --head <branch> --title "<title>" --body-file <SCRATCH>/mr_description.md
       ```
     - **GitLab (`glab`):**
       ```bash
       glab mr create --draft --target-branch <base-branch> --source-branch <branch> --title "<title>" --description "$(cat <SCRATCH>/mr_description.md)" --yes
       ```
     - **Gitea (`tea`):**
       ```bash
       tea pulls create --base <base-branch> --head <branch> --title "Draft: <title>" --description "$(cat <SCRATCH>/mr_description.md)"
       ```
     - **No forge CLI available (fallback):** run `git push -u origin <branch>`, save the complete PR/MR title and body to `<SCRATCH>/mr_description.md`, and print the branch name plus the path to `<SCRATCH>/mr_description.md` so the user can open the PR/MR in their browser.
2. **Required content in `<SCRATCH>/mr_description.md`** (following the repo's PR/MR template and language if specified):
   - Concise summary of what changed and why.
   - If stacked on another open PR/MR, state at the top that this PR/MR depends on it and must merge after it.
   - A dedicated notes section listing every **open question** from Step 4 grilling and every **confirmed review finding left unfixed** from Step 6 (with its one-line reason).
3. **Update `<SCRATCH>` records:**
   - Update `README.md` (`Status: delivered`, `As of: <branch> @ <sha>`, and PR/MR link).
   - Append completed tickets to `checklist.md`.
   - Record each open question and unfixed finding in `handoff.md`.
4. **Clean up:** remove the integration worktree (`git worktree remove <path>`). Keep `<SCRATCH>` as the permanent decision record.

---

## 2. Extend Mode (Adding to the User's Own Open PR/MR)

**Never run a repo's custom new-PR/MR command in extend mode** (those commands often open a new PR/MR, rebase, or force-push).

1. **Re-verify PR/MR state and `<START>` SHA** right before pushing:
   - Re-read the PR/MR (`gh pr view` or `glab mr view`): it must still be open and authored by the current user.
   - Run `git fetch origin <source-branch>` and verify `git rev-parse origin/<source-branch>` still equals `<START>`.
   - **If anything changed, stop (blocked):**
     - If the remote branch moved, report the new head and offer to rebase this run's local commits onto it, re-run Step 6 checks, and push—only if the user agrees.
     - If the PR/MR was merged or closed, offer to open a new PR/MR instead—only if the user agrees.
2. **Plain fast-forward push:**
   ```bash
   git push origin HEAD:<source-branch>
   ```
   If rejected, stop and report the block. **Never** retry with `--force` or `--force-with-lease`.
3. **Append one section to the PR/MR description:**
   - Fetch the current description right before updating; keep every existing word intact.
   - Append one new section at the end (in the profile's language):
     - Title of the added work
     - 2–5 bullets summarizing what was added
     - Commit range `<START>..<new-head-sha>`
     - Open questions and unfixed review findings (each with its reason)
   - Write back without modifying title, labels, reviewers, draft state, or target branch:
     - **GitHub:** `gh pr edit <N> -R <owner/repo> --body-file <file>`
     - **GitLab:** `glab mr update <N> -R <project> --description "$(cat <file>)"`
     - **Fallback (no forge CLI):** save the appended section to `<SCRATCH>/mr_description.md` and present it for the user to paste into the PR/MR description.
4. **Update `<SCRATCH>` records:**
   - Append the new section under a dated heading in `<SCRATCH>/mr_description.md`.
   - Update `README.md`, `checklist.md`, and `handoff.md`.
5. **Verify and clean up:**
   - Confirm commits landed on remote: `git merge-base --is-ancestor <integration-branch> origin/<source-branch>`.
   - Remove the integration worktree (`git worktree remove <path>`) and delete the local temporary integration branch (`git branch -D <integration-branch>`). Keep `<SCRATCH>`.
