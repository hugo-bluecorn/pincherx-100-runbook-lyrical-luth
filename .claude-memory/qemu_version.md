---
name: QEMU source tree version pin
description: Exact commit, tag, and path for the QEMU source we have indexed locally — used to detect drift when consulting memory
type: reference
originSessionId: f3574516-15d3-4ca6-8f45-0497cd8cd966
---
Local QEMU source tree:
- Path: `/home/hugo-bluecorn/robots/pincherx_100/git/qemu`
- Branch: `master`
- Commit at indexing time: `ee7eb612be` ("Merge tag 'single-binary-20260506'
  of https://github.com/philmd/qemu into staging")
- Describe: `v11.0.0-759-gee7eb612be`
- Indexed: 2026-05-09

Important notes:
- This is upstream QEMU master, *not* the Ubuntu-packaged QEMU we'll
  actually run inside the guest setup. Ubuntu 24.04/26.04 ship QEMU 8.x/9.x
  in apt; the host Ubuntu's QEMU is what executes the VM, while this tree
  is for understanding internals.
- When memory references file paths or line numbers, they are valid as of
  this commit. Before relying on a specific line/path, run `git log -1 --
  <path>` in the tree, or grep for the symbol — upstream code moves.
- For Ubuntu's actual shipped behavior, check `apt show qemu-system-x86`
  and the Debian/Ubuntu packaging patches in `/usr/share/doc/qemu-system-*`
  — upstream master may have features or removals not yet in apt.
