# AGENTS.md

Project ini memakai planning-with-files. Baca dulu sebelum menyentuh kode:

- Plan aktif (v1.10 Godot 4.8 HD-2D Overhaul): `.planning/2026-12-29-hinel-godot-3d/task_plan.md` (Goal, Next Step, fase)
- Peta kode + arsitektur + aturan wajib: `.planning/2026-12-29-hinel-godot-3d/findings.md`
- Log sesi + baseline test: `.planning/2026-12-29-hinel-godot-3d/progress.md`
- Plan legacy web (v0.10): `.planning/2026-10-21-hinel-framework/`

Skema versi proyek:
- Baseline: `0.10`
- Major update (`+1.00`): mis. `1.10`
- Minor update / bug fixes (`+0.10`): mis. `0.20`, `1.20`
- Small fixes (`+0.01`): mis. `0.11`, `1.11`

Saat melanjutkan: baca `task_plan.md`, kerjakan `## Next Step`, lalu perbarui `progress.md` setelah tiap fase.
Pin plan saat sesi paralel: `$env:PLAN_ID='2026-12-29-hinel-godot-3d'`.

Verifikasi wajib sebelum selesai:
- Godot 4 (`godot/`): `godot --headless --path godot --import`, headless unit tests & content validator, `check_godot_project.py`, `check_scripts_compile.gd`.
- Legacy web (jangan sampai rusak): `npm test`, `npm run build`, `npm run validate-content`.
Repo ini belum berupa git repository — jangan andalkan `git diff`.

For any game-development task, load the `router` skill first and follow the skill it points to.
