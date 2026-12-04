#!/usr/bin/env node
// Focus the Nth tab (list order) of the focused workspace.
// herdr's switch_tab only accepts 1..9; this backs prefix+0 for tab 10.
// Node port of focus-tab for Windows (no sh/jq there); windows/install.ps1 points the config at it.
const { execFileSync } = require('child_process');

const HERDR = process.env.HERDR_BIN_PATH || 'herdr';
const n = parseInt(process.argv[2], 10);
if (!(n > 0)) {
  console.error('usage: focus-tab.js N');
  process.exit(1);
}

const run = (args) => execFileSync(HERDR, args, { windowsHide: true, timeout: 5000 });
const tabs = JSON.parse(run(['tab', 'list'])).result.tabs;
const focused = tabs.find((t) => t.focused);
if (!focused) process.exit(0);
const tab = tabs.filter((t) => t.workspace_id === focused.workspace_id)[n - 1];
if (tab) run(['tab', 'focus', tab.tab_id]);
