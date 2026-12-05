# Third-party toolboxes

`main_replication.m` and the `run_*.m` scripts add these folders to the MATLAB
path themselves. **Do not `addpath` them by hand and do not let them
auto-update.** Versions are pinned.

| Toolbox      | Version | In this package? | Upstream |
|--------------|---------|------------------|----------|
| BEAR toolbox | 5.2.2   | **No**: install it (below) | https://github.com/european-central-bank/BEAR-toolbox |
| export_fig   | 3.x     | Yes (`export_fig/`, BSD 3-Clause) | https://github.com/ojwoodford/export_fig |

## Installing BEAR 5.2.2

The BEAR End User Licence Agreement (European Central Bank) grants a right to
use and modify the toolbox but not to distribute it without the ECB's
permission, so this package does not include it. Install the exact release
the paper used:

```bash
git clone --branch v5.2.2 --depth 1 https://github.com/european-central-bank/BEAR-toolbox.git toolboxes/BEAR-toolbox
```

or download the `v5.2.2` release from the repository and unzip it so that
`toolboxes/BEAR-toolbox/tbx/bear/BEARmain.m` exists.

- Release tag `v5.2.2`, commit `29551e6ba54f333a3f3f51ca4518ea967fc5a0f1`.
- The estimates in the paper were produced with an unmodified copy of this
  release: all 1,139 files used match the tag's git blob hashes.
- `check_inputs.m` stops every estimation script with a message pointing
  here if BEAR is missing.

## Notes

- **BEAR 5.2.2** provides `BEARmain` and `BEARsettings`, called by the specs in
  `../settings/`.
- **export_fig** is used only to write `../figures/fig*.png` at `-r300`. BSD
  3-Clause (`export_fig/LICENSE`). PNG export needs no Ghostscript.
