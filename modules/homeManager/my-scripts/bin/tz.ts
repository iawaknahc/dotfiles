#!/usr/bin/env node
console.log("TZ:     " + (process.env.TZ ?? "(unset)"));
delete process.env.TZ;
console.log("system: " + Intl.DateTimeFormat().resolvedOptions().timeZone);
